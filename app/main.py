import json, os, sys, threading, time

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

if "--worker" in sys.argv:
    import worker
    worker.main()
    sys.exit()

if sys.platform == "win32":
    from store import DIR
    sys.stdout = sys.stderr = open(os.path.join(DIR, "log.txt"), "w", encoding="utf-8", buffering=1)

from PySide6.QtCore import QByteArray, QObject, QProcess, QTimer, QUrl, Qt, Signal, Slot, qInstallMessageHandler
from PySide6.QtNetwork import QLocalServer, QLocalSocket

SOCKET = "afterglow-" + (os.environ.get("USERNAME") or os.environ.get("USER") or "me") + os.environ.get("AFTERGLOW_INSTANCE", "")


def hand_over(args):
    """If Afterglow is already open, give it the files and leave."""
    s = QLocalSocket()
    s.connectToServer(SOCKET)
    if not s.waitForConnected(150):
        return False
    import native
    native.let_others_front()
    s.write(json.dumps([os.path.abspath(a) if "://" not in a else a for a in args]).encode() + b"\n")
    s.waitForBytesWritten(1000)
    s.disconnectFromServer()
    return True


ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]

from PySide6.QtGui import QColor, QFontDatabase, QGuiApplication, QIcon, QImage, QPainter, QSurfaceFormat
from PySide6.QtQml import QQmlApplicationEngine, QQmlPropertyMap, qmlRegisterType
from PySide6.QtQuick import QQuickImageProvider, QQuickWindow, QSGRendererInterface

import captions, names, native
from store import Store, cache, key_for

N = 160
DUSK = ["#1d1c40", "#3a2358", "#6b2c62", "#b2405a", "#ee6a47", "#ffab62", "#ee6a47", "#8c3560", "#33245a", "#1d1c40"]


def url(path):
    return QUrl.fromLocalFile(path).toString() if path and os.path.isfile(path) else ""


class Bars(QQuickImageProvider):
    """The colour timeline of each file: one column of light per moment."""

    def __init__(self):
        super().__init__(QQuickImageProvider.ImageType.Image)
        self.live = {}
        self.dusk = QImage(N, 12, QImage.Format.Format_RGB32)
        for x in range(N):
            f = x / (N - 1) * (len(DUSK) - 1); i = min(int(f), len(DUSK) - 2); a, b = QColor(DUSK[i]), QColor(DUSK[i + 1]); k = f - i
            c = QColor.fromRgbF(a.redF() + (b.redF() - a.redF()) * k, a.greenF() + (b.greenF() - a.greenF()) * k, a.blueF() + (b.blueF() - a.blueF()) * k)
            for y in range(12):
                self.dusk.setPixelColor(x, y, c)

    def requestImage(self, ident, size, _req):
        key = ident.split("/")[0]
        img = self.live.get(key)
        if img is None:
            f = cache(key, "bar.png") if key else ""
            img = QImage(f) if f and os.path.isfile(f) else self.dusk
        return img


class Backend(QObject):
    asked = Signal(list)
    ended = Signal()
    propSeen = Signal(str, object)
    toast = Signal(str, str)
    opened = Signal()
    left = Signal()
    scanned = Signal(list)
    posterReady = Signal(str)

    def __init__(self, bars):
        super().__init__()
        self.store, self.bars = Store(), bars
        s = self.store.settings
        self.p = QQmlPropertyMap()
        for k, v in dict(open=False, pause=True, pos=0.0, dur=0.0, title="", detail="", path="", vw=0, vh=0, volume=s["volume"], mute=s["mute"],
                         speed=1.0, busy=False, audioOnly=False, subs=[], audios=[], sid=0, aid=0, chapters=[], playlist=[], index=-1, a=-1.0, b=-1.0,
                         key="", bar="", barDone=False, accent="#ff9d5c", accents=[], info="", subDelay=0.0, audioDelay=0.0,
                         aspect="auto", zoom=0.0, brightness=0, contrast=0, saturation=0, gamma=0, look="natural", rotate=0, seekable=True,
                         history=[], library=[], scanning=False, cover="", subText="", subOutline="", subTop=False, subHere=False).items():
            self.p.insert(k, v)
        self.s = QQmlPropertyMap()
        for k, v in s.items():
            self.s.insert(k, v)
        self.s.valueChanged.connect(self._setting)
        self.paths, self.queue, self.is_ready, self.win = [], None, False, None
        self._pos = 0.0; self._got = set(); self._acc = {}; self._start = 0; self._wants_front = False; self._failed_in_row = 0
        self.asked.connect(self._open_paths)
        self.propSeen.connect(self._prop)
        self.scanned.connect(self._scanned)
        self.tick = QTimer(self, interval=100, timeout=self._tick); self.tick.start()
        self.autosave = QTimer(self, interval=8000, timeout=self._remember); self.autosave.start()
        self.saver = QTimer(self, interval=700, singleShot=True, timeout=self.store.save)
        self.paint = QTimer(self, interval=140, singleShot=True, timeout=self._paint_bar)
        self._history(); self._start_worker(); QTimer.singleShot(600, self.rescan); self._refresh_still()

    # ---- player -------------------------------------------------------------------------------
    def bind(self, player):
        self.m = player
        s = self.store.settings
        player["volume"] = s["volume"]; player["mute"] = s["mute"]
        self._apply_audio(); self._apply_quality()
        if getattr(self, "_player_subs", None): self.put("sub-scale", self._player_subs[0]); self.put("sub-pos", self._player_subs[1])
        for n in ("pause", "duration", "track-list", "chapter-list", "dwidth", "dheight", "eof-reached", "core-idle", "paused-for-cache", "seeking",
                  "sid", "aid", "video-codec", "hwdec-current", "container-fps", "video-params/gamma", "seekable", "media-title", "width", "height",
                  "sub-text", "current-tracks/sub"):
            player.observe_property(n, self._seen)

        @player.property_observer("time-pos")
        def _t(_n, v):
            if v is not None: self._pos = v

        @player.event_callback("end-file")
        def _end(e):
            d = str(e.as_dict() if hasattr(e, "as_dict") else e).lower()
            if "error" in d: self.propSeen.emit("!failed", d)

        @player.event_callback("file-loaded")
        def _loaded(_e): self.propSeen.emit("!loaded", None)

    def _seen(self, name, value):
        if name == "sub-text" and value:   # announced as plain text; the styled form has to be asked for
            try: value = self.m._get_property("sub-text-ass") or value
            except Exception: pass
        elif name == "current-tracks/sub" and value:
            try: value = dict(value, header=self.m._get_property("sub-ass-extradata"))
            except Exception: pass
        self.propSeen.emit(name, value)

    def do(self, *args):
        """Every command is asynchronous: the UI never waits for the decoder."""
        try:
            self.m.command_async(*[str(a) for a in args])
        except Exception as e:
            print("command", args, e)

    def put(self, name, value):
        self.do("set", name, {True: "yes", False: "no"}.get(value, value) if isinstance(value, bool) else value)

    @Slot(str, object)
    def _prop(self, n, v):
        P = self.p
        if n == "pause":
            P.insert("pause", bool(v)); native.awake(P.value("open") and not v)
            if v: self._remember()
        elif n == "duration": P.insert("dur", float(v or 0))
        elif n in ("dwidth", "dheight"): P.insert("vw" if n == "dwidth" else "vh", int(v or 0))
        elif n == "paused-for-cache": P.insert("busy", bool(v))
        elif n == "seekable": P.insert("seekable", bool(v))
        elif n in ("sid", "aid"): P.insert(n, int(v) if isinstance(v, int) and not isinstance(v, bool) else 0)
        elif n == "chapter-list":
            P.insert("chapters", [{"t": float(c.get("time", 0)), "title": c.get("title") or f"Chapter {i + 1}"} for i, c in enumerate(v or [])])
        elif n == "sub-text":
            text, outline, top = captions.markup(v)
            if text: P.insert("subTop", top)
            P.insert("subOutline", outline); P.insert("subText", text)
        elif n == "current-tracks/sub": self._choose_subs(v or {})
        elif n == "track-list": self._tracks(v or [])
        elif n == "eof-reached":
            if v and P.value("open"): self._finished()
        elif n == "!loaded": self._loaded()
        elif n == "!failed": self._failed()
        if n in ("video-codec", "hwdec-current", "container-fps", "video-params/gamma", "width", "height"):
            self._facts = getattr(self, "_facts", {}); self._facts[n] = v; self._info()

    def _info(self):
        f = self._facts; w, h = f.get("width") or 0, f.get("height") or 0
        bits = []
        if w and h and not self.p.value("audioOnly"):
            bits.append("8K" if w >= 7000 else "4K" if w >= 3800 else "1440p" if h > 1100 and w > 2000 else "1080p" if w >= 1900 or h >= 1080 else "720p" if w >= 1200 or h >= 720 else f"{h}p")
            if f.get("container-fps"): bits.append(f"{round(f['container-fps'])} fps")
            if f.get("video-params/gamma") in ("pq", "hlg"): bits.append("HDR")
            if f.get("hwdec-current") not in (None, "", "no"): bits.append("GPU decoding")
        self.p.insert("info", ",  ".join(bits))

    LANG = {"eng": "English", "en": "English", "hin": "Hindi", "hi": "Hindi", "jpn": "Japanese", "ja": "Japanese", "spa": "Spanish", "es": "Spanish", "fre": "French",
            "fra": "French", "fr": "French", "ger": "German", "deu": "German", "de": "German", "ita": "Italian", "it": "Italian", "kor": "Korean", "ko": "Korean",
            "chi": "Chinese", "zho": "Chinese", "zh": "Chinese", "tam": "Tamil", "ta": "Tamil", "tel": "Telugu", "te": "Telugu", "mal": "Malayalam", "ml": "Malayalam",
            "kan": "Kannada", "ben": "Bengali", "mar": "Marathi", "pan": "Punjabi", "guj": "Gujarati", "urd": "Urdu", "por": "Portuguese", "pt": "Portuguese",
            "rus": "Russian", "ru": "Russian", "ara": "Arabic", "ar": "Arabic", "tur": "Turkish", "pol": "Polish", "dut": "Dutch", "nld": "Dutch", "tha": "Thai", "vie": "Vietnamese", "ind": "Indonesian"}

    def _tracks(self, tl):
        subs, auds = [], []
        for t in tl:
            lang = self.LANG.get((t.get("lang") or "").lower().split("-")[0], (t.get("lang") or "").upper())
            name = t.get("title") or ""
            if t["type"] == "sub":
                label = lang or name or f"Subtitle {t['id']}"
                sub = name if lang and name.lower() != lang.lower() else ""
                if t.get("external"): sub = sub or "From a file"
                subs.append({"id": t["id"], "label": label, "note": sub})
            elif t["type"] == "audio":
                ch = {1: "Mono", 2: "Stereo", 6: "5.1", 8: "7.1"}.get(t.get("demux-channel-count") or 0, "")
                codec = {"eac3": "Dolby Digital Plus", "ac3": "Dolby Digital", "truehd": "Dolby TrueHD", "dts": "DTS", "aac": "AAC", "flac": "FLAC", "opus": "Opus", "mp3": "MP3"}.get(t.get("codec") or "", (t.get("codec") or "").upper())
                auds.append({"id": t["id"], "label": lang or name or f"Track {t['id']}", "note": " ".join(x for x in (codec, ch) if x)})
        self.p.insert("subs", subs); self.p.insert("audios", auds)
        real = [t for t in tl if t["type"] == "video" and not t.get("albumart") and not t.get("image")]
        self.p.insert("audioOnly", bool(tl) and not real)
        self.p.insert("cover", "yes" if any(t["type"] == "video" for t in tl) else "")

    # ---- opening ------------------------------------------------------------------------------
    def ready(self):
        if not self.is_ready:
            self.is_ready = True; self._apply_quality()
            if self.queue: q, self.queue = self.queue, None; self._open_paths(q)

    @Slot(list)
    def openUrls(self, urls):
        self._open_paths([u.toLocalFile() if isinstance(u, QUrl) and u.isLocalFile() else (QUrl(u).toLocalFile() if str(u).startswith("file:") else
                          (u.toString() if isinstance(u, QUrl) else str(u))) for u in urls])

    @Slot(str)
    def openPath(self, path):
        self._open_paths([path])

    @Slot(list)
    def _open_paths(self, paths):
        paths = [p if "://" in p else os.path.normpath(p) for p in paths if p]
        if self._wants_front and self.win: native.front(self.win)
        if not paths: return
        if not self.is_ready:
            self.queue = paths; return
        subs = [p for p in paths if names.ext(p) in names.SUBS]
        rest = [p for p in paths if p not in subs]
        if subs and not rest:
            if self.p.value("open"):
                for q in subs: self.do("sub-add", q, "select")
                self.toast.emit("subtitles", "Subtitles added")
            else: self.toast.emit("subtitles", "Open a video first, then drop the subtitles on it")
            return
        files = []
        for q in rest:
            if os.path.isdir(q):
                files += sorted((f for f in names.walk(q)), key=lambda f: (os.path.dirname(f).lower(), names.natural(f)))
            else: files.append(q)
        if not files:
            self.toast.emit("folder-open", "No videos in that folder"); return
        if len(files) == 1 and "://" not in files[0]:
            if not os.path.isfile(files[0]):
                self.toast.emit("folder-open", "That file has been moved or deleted"); return
            first = files[0]; self.paths = names.siblings(first); at = self.paths.index(first)
        else: self.paths, at = files, 0
        self.p.insert("playlist", [{"title": t, "detail": d, "path": q} for q in self.paths for t, d in [names.pretty(q)]])
        self._pending_subs = subs
        self.play(at)

    @Slot(int)
    def play(self, i):
        if not 0 <= i < len(self.paths): return
        self._leave()
        path = self.paths[i]; P = self.p
        title, detail = names.pretty(path); key = key_for(path)
        self._pos = 0.0; self._facts = {}
        self._start = self.store.resume_at(path)
        for k, v in dict(index=i, path=path, title=title, detail=detail, key=key, pos=float(self._start), dur=0.0, a=-1.0, b=-1.0, subs=[], audios=[], chapters=[],
                         info="", busy=True, pause=False, subDelay=0.0, audioDelay=0.0, accent="#ff9d5c", accents=[], barDone=False).items():
            P.insert(k, v)
        if self.store.settings["loop"] != "one": self.put("loop-file", "no")
        self.put("sub-delay", 0); self.put("audio-delay", 0); self.put("ab-loop-a", "no"); self.put("ab-loop-b", "no")
        self.put("start", f"{self._start:.2f}" if self._start else "none")
        self.do("loadfile", path); self.put("pause", False)
        self._got, self._acc = set(), {}
        self._load_bar(key)
        P.insert("open", True); native.awake(True)
        self.opened.emit()

    def _loaded(self):
        self.p.insert("busy", False); self._failed_in_row = 0
        self.put("start", "none")
        for q in getattr(self, "_pending_subs", []): self.do("sub-add", q, "select")
        self._pending_subs = []
        if self._start: self.toast.emit("resume", str(self._start))
        path = self.p.value("path")
        if "://" not in path:
            self._tell(job="story", key=self.p.value("key"), path=path)

    def _failed(self):
        self.p.insert("busy", False)
        self.toast.emit("x", f"Can't play “{self.p.value('title')}”. The file may be damaged or incomplete")
        self._failed_in_row += 1
        i = self.p.value("index")
        if self._failed_in_row < 3 and i + 1 < len(self.paths) and len(self.paths) > 1: QTimer.singleShot(1200, lambda: self.play(i + 1) if self.p.value("index") == i else None)
        else: self.home()

    def _finished(self):
        self._remember(at_end=True)
        i, loop = self.p.value("index"), self.store.settings["loop"]
        if loop == "one": self.seek(0, True); self.put("pause", False)
        elif self.store.settings["autoplay"] and i + 1 < len(self.paths): self.play(i + 1)
        elif loop == "all": self.play(0)
        else: self.ended.emit(); native.awake(False)

    def _leave(self):
        if self.p.value("open") and self.p.value("dur"):
            self._remember(); path = self.p.value("path")
            if not self.p.value("audioOnly") and "://" not in path:
                self._tell(job="poster", key=self.p.value("key"), path=path, name="still.jpg", t=max(0, min(self._pos, self.p.value("dur") * .96)), w=1280, urgent=True)

    @Slot()
    def home(self):
        self._leave(); self.do("stop"); self._tell(job="stop"); self.p.insert("open", False); self.p.insert("pause", True); native.awake(False); self._history(); self.left.emit()

    # ---- transport ----------------------------------------------------------------------------
    @Slot()
    def toggle(self):
        if self.p.value("dur") and self._pos >= self.p.value("dur") - .3 and self.p.value("pause"): self.seek(0, True)
        self.put("pause", not self.p.value("pause"))

    @Slot(float, bool)
    def seek(self, t, exact):
        d = self.p.value("dur"); t = max(0.0, min(t, d - .05) if d else t)
        self._pos = t; self._hold = time.monotonic() + .25; self.p.insert("pos", t)
        self.do("seek", f"{t:.3f}", "absolute+exact" if exact else "absolute+keyframes")

    @Slot(float)
    def skip(self, by): self.seek(self._pos + by, True)

    @Slot()
    def next(self):
        i = self.p.value("index") + 1
        if i < len(self.paths): self.play(i)
        elif self.store.settings["loop"] == "all": self.play(0)

    @Slot()
    def prev(self):
        if self._pos > 5 or self.p.value("index") <= 0: self.seek(0, True)
        else: self.play(self.p.value("index") - 1)

    @Slot(int)
    def step(self, d): self.do("frame-step" if d > 0 else "frame-back-step")

    @Slot(str, "QVariant")
    def setVideo(self, k, v):
        """Live picture and sync settings that belong to this file only."""
        self.p.insert(k, v)
        if k == "aspect":
            self.put("video-aspect-override", v if ":" in v else "-1"); self.put("panscan", 1 if v == "fill" else 0); return
        mp = {"zoom": "video-zoom", "subDelay": "sub-delay", "audioDelay": "audio-delay", "rotate": "video-rotate"}.get(k, k)
        if mp: self.put(mp, v)

    @Slot(float)
    def volume(self, v):
        v = max(0, min(150, round(v))); self.p.insert("volume", v); self.put("volume", v); self.s.insert("volume", v); self._setting("volume", v)
        if self.p.value("mute") and v: self.mute(False)

    @Slot(bool)
    def mute(self, on): self.p.insert("mute", on); self.put("mute", on); self._setting("mute", on)

    @Slot(str, int)
    def track(self, kind, ident): self.put(kind, ident if ident else "no")

    @Slot(str)
    def look(self, name):
        b, c, s, g = {"natural": (0, 0, 0, 0), "vivid": (0, 8, 22, 0), "cinema": (-2, 5, -6, -2), "bright": (6, 4, 6, 12)}[name]
        self.p.insert("look", name)
        for k, v in (("brightness", b), ("contrast", c), ("saturation", s), ("gamma", g)): self.setVideo(k, v)

    @Slot(result=str)
    def abLoop(self):
        P = self.p
        if P.value("a") < 0: P.insert("a", self._pos); self.put("ab-loop-a", f"{self._pos:.3f}"); return "Loop starts here. Press again to set the end"
        if P.value("b") < 0 and self._pos > P.value("a") + .2: P.insert("b", self._pos); self.put("ab-loop-b", f"{self._pos:.3f}"); return "Looping this part"
        P.insert("a", -1.0); P.insert("b", -1.0); self.put("ab-loop-a", "no"); self.put("ab-loop-b", "no"); return "Loop off"

    @Slot()
    def shot(self):
        d = os.path.join(os.path.expanduser("~"), "Pictures", "Afterglow")
        try: os.makedirs(d, exist_ok=True)
        except OSError: return
        safe = "".join(c for c in self.p.value("title") if c not in '<>:"/\\|?*')[:80]
        t = int(self._pos); f = os.path.join(d, f"{safe} {t // 3600:02d}.{t // 60 % 60:02d}.{t % 60:02d}.png"); n = 2
        while os.path.exists(f): f = f"{f[:-4].split(' (')[0]} ({n}).png"; n += 1
        self.do("screenshot-to-file", f, "video"); self.toast.emit("camera", "Frame saved to Pictures, Afterglow")

    @Slot(str)
    def reveal(self, path): native.reveal(path)

    def _tick(self):
        if self.p.value("open") and time.monotonic() > getattr(self, "_hold", 0) and abs(self._pos - self.p.value("pos")) > .02:
            self.p.insert("pos", float(self._pos)); a = self.p.value("accents"); d = self.p.value("dur")
            if a and d:
                c = a[min(len(a) - 1, int(self._pos / d * len(a)))]
                if c != self.p.value("accent"): self.p.insert("accent", c)

    # ---- settings -----------------------------------------------------------------------------
    @Slot(str, "QVariant")
    def setSetting(self, k, v): self.s.insert(k, v); self._setting(k, v)

    def _setting(self, k, v):
        self.store.settings[k] = v; self.saver.start()
        if not hasattr(self, "m"): return
        if k in ("night", "voice"): self._apply_audio()
        elif k == "quality": self._apply_quality()
        elif k == "loop": self.put("loop-file", "no")

    def _apply_audio(self):
        s, f = self.store.settings, []
        if s["voice"]: f += ["equalizer=f=220:t=q:w=0.8:g=-3", "equalizer=f=2600:t=q:w=1.1:g=5"]
        if s["night"]: f += ["dynaudnorm=f=250:g=11:p=0.7:m=6"]
        self.put("af", "lavfi=[" + ",".join(f) + "]" if f else "")

    def _apply_quality(self):
        import engine
        q = self.store.settings["quality"] and not engine.LIVE.get("software")
        for k, v in (("scale", "lanczos" if q else "bilinear"), ("cscale", "spline36" if q else "bilinear"), ("dscale", "mitchell" if q else "bilinear"), ("deband", q)): self.put(k, v)

    @Slot(float, float)
    def playerSubs(self, scale, pos):
        """Size and height for the tracks the player draws; called for every step of an animation."""
        now = (round(scale, 3), round(pos, 1))
        if now != getattr(self, "_player_subs", None):
            self._player_subs = now
            if hasattr(self, "m"): self.put("sub-scale", now[0]); self.put("sub-pos", now[1])

    def _choose_subs(self, track):
        here = captions.drawn_here(track.get("codec"), track.get("header"))
        self.p.insert("subHere", here); self.put("sub-visibility", not here)

    # ---- history and library ------------------------------------------------------------------
    def _remember(self, at_end=False):
        P = self.p
        if P.value("open") and P.value("dur") and "://" not in P.value("path"):
            self.store.note(P.value("path"), P.value("dur") if at_end else self._pos, P.value("dur"), P.value("key")); self.store.save()

    def _entry(self, path, h=None):
        t, d = names.pretty(path); h = h or self.store.history.get(path) or {}
        key = h.get("key") or key_for(path)
        return {"path": path, "title": t, "detail": d, "key": key, "pos": h.get("pos", 0), "dur": h.get("dur", 0), "done": h.get("done", False),
                "still": url(cache(key, "still.jpg")), "poster": url(cache(key, "poster.jpg")), "bar": "image://bar/" + key if os.path.isfile(cache(key, "bar.png")) else "",
                "folder": os.path.basename(os.path.dirname(path)), "audio": names.ext(path) in names.AUDIO}

    def _history(self):
        rows = sorted(self.store.history.items(), key=lambda kv: -kv[1].get("last", 0))
        out = []
        for path, h in rows:
            if os.path.isfile(path): out.append(self._entry(path, h))
            if len(out) >= 24: break
        self.p.insert("history", out)

    def _refresh_still(self):
        """The app was closed mid-film: draw the frame it stopped on, for the top of the library."""
        for e in self.p.value("history")[:4]:
            h = self.store.history[e["path"]]
            if not e["audio"] and (h.pop("stale", False) or not e["still"]):
                self._tell(job="poster", key=e["key"], path=e["path"], name="still.jpg", t=e["pos"] or e["dur"] * .3, w=1280, urgent=True)

    @Slot(str)
    def forget(self, path): self.store.history.pop(path, None); self.store.save(); self._history()

    @Slot("QVariant")
    def addFolder(self, u):
        d = os.path.normpath(QUrl(u).toLocalFile()); f = list(self.store.settings["folders"])
        if d not in f: f.append(d); self.setSetting("folders", f)
        self.rescan()

    @Slot(str)
    def removeFolder(self, d): self.setSetting("folders", [x for x in self.store.settings["folders"] if x != d]); self.rescan()

    @Slot()
    def rescan(self):
        roots = [os.path.join(os.path.expanduser("~"), "Videos")] + list(self.store.settings["folders"])
        self.p.insert("scanning", True)

        def work():
            seen, out = set(), []
            for r in roots:
                for f in names.walk(r):
                    if f not in seen:
                        seen.add(f)
                        try: out.append((os.stat(f).st_mtime, f))
                        except OSError: pass
            out.sort(reverse=True)
            self.scanned.emit([self._entry(f) for _, f in out[:1500]])
        threading.Thread(target=work, daemon=True).start()

    def _scanned(self, rows): self.p.insert("library", rows); self.p.insert("scanning", False)

    @Slot(str, str)
    def wantPoster(self, path, key): self._tell(job="poster", key=key, path=path, name="poster.jpg")

    @Slot(str, str, result=str)
    def picture(self, key, name): return url(cache(key, name))

    # ---- worker and the colour timeline -------------------------------------------------------
    def _start_worker(self):
        self.w = QProcess(self)
        self.w.setProcessChannelMode(QProcess.ProcessChannelMode.SeparateChannels)
        self.w.readyReadStandardOutput.connect(self._heard)
        self.w.readyReadStandardError.connect(lambda: print("[worker]", bytes(self.w.readAllStandardError()).decode("utf-8", "replace")[-600:]))
        self._restarts = getattr(self, "_restarts", 0)

        def gone(*_):
            self._restarts += 1
            if self._restarts < 4: QTimer.singleShot(1500, self._start_worker)
        self.w.finished.connect(gone)
        frozen = os.path.basename(sys.executable).lower().startswith("afterglow")
        self.w.start(sys.executable, ["--worker"] if frozen else [os.path.join(HERE, "main.py"), "--worker"])

    def _tell(self, **job): self.w.write(QByteArray(json.dumps(job).encode() + b"\n"))

    def _heard(self):
        while self.w.canReadLine():
            try: m = json.loads(bytes(self.w.readLine()).decode())
            except ValueError: continue
            if m["ev"] == "poster":
                self.posterReady.emit(m["key"])
                if m["name"] == "still.jpg" and not self.p.value("open"): self._history()
            elif m["key"] == self.p.value("key"):
                if m["ev"] == "tick" and not self.p.value("barDone"):
                    self._column(m["i"])
                    if not self.paint.isActive(): self.paint.start()
                elif m["ev"] == "done": self._paint_bar(final=True)

    def _column(self, i):
        img = QImage(cache(self.p.value("key"), f"t{i:03d}.jpg"))
        if img.isNull(): return
        # The middle of the frame, so letterbox bars do not grey the colours.
        img = img.copy(0, img.height() // 7, img.width(), img.height() * 5 // 7).convertToFormat(QImage.Format.Format_RGB32)
        self._got.add(i)
        col = img.scaled(1, 12, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
        q = QPainter(self._bar); q.drawImage(i, 0, col); q.end()
        tiny = img.scaled(12, 7, Qt.AspectRatioMode.IgnoreAspectRatio, Qt.TransformationMode.SmoothTransformation)
        best, score = None, -1
        for y in range(7):
            for x in range(12):
                c = tiny.pixelColor(x, y); sc = c.hsvSaturationF() * (c.valueF() ** .6)
                if sc > score: best, score = c, sc
        h = max(best.hslHueF(), 0); sat = best.hslSaturationF()
        # Always light enough to read on black, never louder than the film itself.
        self._acc[i] = QColor.fromHslF(h, min(.92, sat * 1.1) if score > .12 else .10, .70).name()

    def _paint_bar(self, final=False):
        if not self._got: return
        key = self.p.value("key"); have = sorted(self._got); full = QImage(self._bar); q = QPainter(full); acc = []; j = 0
        for i in range(N):
            while j + 1 < len(have) and abs(have[j + 1] - i) <= abs(have[j] - i): j += 1
            if have[j] != i: q.drawImage(i, 0, self._bar.copy(have[j], 0, 1, 12))
            acc.append(self._acc[have[j]])
        q.end()
        self.bars.live = {key: full}
        self.rev = getattr(self, "rev", 0) + 1
        self.p.insert("bar", f"image://bar/{key}/{self.rev}"); self.p.insert("accents", acc)
        if final:
            self.p.insert("barDone", True)
            try:
                full.save(cache(key, "bar.png"))
                with open(cache(key, "bar.json"), "w") as f: json.dump(acc, f)
            except OSError: pass

    def _load_bar(self, key):
        self._bar = QImage(N, 12, QImage.Format.Format_RGB32); self._bar.fill(QColor("#444"))
        self.p.insert("bar", f"image://bar/{key}")
        try:
            with open(cache(key, "bar.json")) as f: self.p.insert("accents", json.load(f))
            self.p.insert("barDone", True)
        except (OSError, ValueError): pass

    # ---- window -------------------------------------------------------------------------------
    @Slot(bool, result=bool)
    def fullscreen(self, on): return native.fullscreen(self.win, on)

    @Slot(bool)
    def topmost(self, on): native.topmost(self.win, on)

    @Slot(int, int, bool)
    def quit(self, w, h, maximized):
        s = self.store.settings
        if not maximized: s["w"], s["h"] = w, h
        s["maximized"] = maximized; self._remember()
        if self.p.value("open") and self.p.value("path") in self.store.history: self.store.history[self.p.value("path")]["stale"] = True
        self.store.save(); native.awake(False)
        self.w.blockSignals(True); self.w.kill()
        # State is on disk; leaving at once avoids tearing down GL under a live decoder.
        os._exit(0)


def main():
    t0 = time.perf_counter()
    if sys.platform == "win32":
        import ctypes
        ctypes.windll.shell32.SetCurrentProcessExplicitAppUserModelID("Afterglow.Player")
    os.environ.setdefault("QSG_RENDER_LOOP", "threaded")
    os.environ.setdefault("QML_DISABLE_DISTANCEFIELD", "0")
    QQuickWindow.setGraphicsApi(QSGRendererInterface.GraphicsApi.OpenGL)
    fmt = QSurfaceFormat(); fmt.setSwapInterval(1); fmt.setAlphaBufferSize(0); fmt.setDepthBufferSize(0); fmt.setStencilBufferSize(8)
    QSurfaceFormat.setDefaultFormat(fmt)
    app = QGuiApplication(sys.argv)
    app.setApplicationName("Afterglow"); app.setOrganizationName("Afterglow"); app.setApplicationDisplayName("Afterglow")
    if hand_over(ARGS): return
    app.setWindowIcon(QIcon(os.path.join(HERE, "icons", "app.png")))
    import locale
    locale.setlocale(locale.LC_NUMERIC, "C")
    qInstallMessageHandler(lambda t, c, m: print("[qt]", m))
    for f in ("text", "strong", "title"): QFontDatabase.addApplicationFont(os.path.join(HERE, "fonts", f + ".ttf"))
    app.setFont("Glow Text")

    import engine
    qmlRegisterType(engine.VideoSurface, "Afterglow", 1, 0, "VideoSurface")
    bars = Bars(); b = Backend(bars)
    b.bind(engine.make_player(lambda lv, pre, tx: print(f"[mpv/{lv}] {pre}: {tx.strip()}")))
    qml = QQmlApplicationEngine()
    qml.addImageProvider("bar", bars)
    ctx = qml.rootContext()
    ctx.setContextProperty("app", b); ctx.setContextProperty("p", b.p); ctx.setContextProperty("s", b.s)
    demo = os.path.join(HERE, "demo", "Afterglow demo.mkv"); ctx.setContextProperty("demo", demo if os.path.isfile(demo) else "")
    qml.load(QUrl.fromLocalFile(os.path.join(HERE, "qml", "Main.qml")))
    if not qml.rootObjects(): sys.exit(1)
    b.win = qml.rootObjects()[0]
    native.attach(b.win)
    engine.LIVE["item"].ready.connect(b.ready)
    if engine.LIVE["ctx"]: b.ready()

    server = QLocalServer(app); QLocalServer.removeServer(SOCKET); server.listen(SOCKET)

    def incoming():
        c = server.nextPendingConnection()

        def read():
            if c.canReadLine():
                b._wants_front = True
                try: b._open_paths(json.loads(bytes(c.readLine()).decode()))
                finally: b._wants_front = False
        c.readyRead.connect(read); read()
    server.newConnection.connect(incoming)
    if ARGS: b._open_paths([a if "://" in a else os.path.abspath(a) for a in ARGS])
    print(f"ready in {time.perf_counter() - t0:.2f}s")
    b.keep = (qml, server)
    if os.environ.get("AFTERGLOW_SCRIPT"):
        import runpy
        runpy.run_path(os.environ["AFTERGLOW_SCRIPT"], {"app": app, "b": b, "engine": engine})
    code = app.exec()
    os._exit(code)


if __name__ == "__main__":
    main()
