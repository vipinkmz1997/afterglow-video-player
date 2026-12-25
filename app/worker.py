"""Background process that draws posters and the colour timeline.

It runs at low priority in its own process, so a heavy file can never make the player stutter.
Requests arrive as JSON lines on stdin; results are files in the cache plus one JSON line each on stdout.
"""
import json, os, queue, sys, threading, time

N = 160


def order(n):
    """Coarse to fine, so the timeline is useful within a second."""
    seen, out, step = set(), [], 32
    while step:
        for i in range(step // 2 if step > 1 else 0, n, step):
            if i not in seen:
                seen.add(i); out.append(i)
        step //= 2
    return out + [i for i in range(n) if i not in seen]


def main():
    if sys.platform == "win32":
        import ctypes
        ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(-1), 0x4000)
    else:
        os.nice(10)
    from PySide6.QtGui import QImage
    import engine, mpv
    from store import cache

    out = os.fdopen(os.dup(1), "w", encoding="utf-8", buffering=1)

    def say(**k):
        out.write(json.dumps(k) + "\n"); out.flush()

    inbox = queue.Queue()

    def reader():
        for line in sys.stdin:
            try:
                inbox.put(json.loads(line))
            except ValueError:
                pass
        os._exit(0)
    threading.Thread(target=reader, daemon=True).start()

    p = mpv.MPV(vo="libmpv", ao="null", aid="no", sid="no", hwdec="no", pause=True, keep_open="yes", idle="yes", osc="no", osd_level=0, terminal="no",
                ytdl="no", config="no", hr_seek="no", vd_lavc_threads=2, vd_lavc_fast="yes", vd_lavc_skiploopfilter="all",
                vd_lavc_software_fallback="yes", audio_display="embedded-first", demuxer_max_bytes="24MiB", demuxer_max_back_bytes="4MiB",
                sws_scaler="bilinear", cache="no")
    soft = engine.SoftRender(p)
    ev = threading.Event()
    state = {"fail": False, "loaded": None}

    @p.event_callback("playback-restart")
    def _r(_): ev.set()

    @p.event_callback("end-file")
    def _e(e):
        if "error" in str(e.as_dict() if hasattr(e, "as_dict") else e).lower():
            state["fail"] = True; ev.set()

    def load(path):
        if state["loaded"] == path:
            return True
        state["loaded"] = None
        ev.clear(); state["fail"] = False
        p.command("loadfile", path)
        if not ev.wait(12) or state["fail"]:
            return False
        state["loaded"] = path
        return True

    def frame(t, w, exact=False):
        ev.clear()
        try:
            p.command("seek", f"{t:.2f}", "absolute+exact" if exact else "absolute+keyframes")
        except Exception:
            return None
        if not ev.wait(6):
            return None
        time.sleep(.004)
        dw, dh = p.dwidth or 0, p.dheight or 0
        if not dw or not dh:
            return None
        h = max(2, round(w * dh / dw)) & ~1
        if h > w * 1.4:
            h = int(w * 1.4) & ~1; w = max(2, round(h * dw / dh)) & ~1
        raw, off, stride = soft.grab(w, h)
        import ctypes
        return QImage(ctypes.string_at(ctypes.addressof(raw) + off, stride * h), w, h, stride, QImage.Format.Format_RGB32).copy()

    def save(img, *where, q=82):
        f = cache(*where); os.makedirs(os.path.dirname(f), exist_ok=True)
        tmp = f + ".part"
        img.save(tmp, "JPG", q); os.replace(tmp, f)

    def story(job):
        key = job["key"]
        if not load(job["path"]) or not p.dwidth:
            say(ev="none", key=key); return
        dur = p.duration or 0
        if dur < 2 or (p.current_tracks or {}) is None:
            say(ev="none", key=key); return
        n = N
        # Short clips have fewer key frames than the timeline has columns, so decode to the exact spot.
        exact = dur < 960 and (p.dheight <= 1440 or dur < 150)
        for i in order(n):
            f = cache(key, f"t{i:03d}.jpg")
            if not os.path.isfile(f):
                if not load(job["path"]):
                    return
                img = frame((i + .5) * dur / n, 288, exact)
                if img is None:
                    continue
                save(img, key, f"t{i:03d}.jpg", q=74)
            say(ev="tick", key=key, i=i, n=n)
            yield
        say(ev="done", key=key, n=n)

    def poster(job):
        key, name = job["key"], job["name"]
        if load(job["path"]):
            dur = p.duration or 0
            t = job.get("t")
            img = frame(t if t is not None else dur * .22, job.get("w", 560), t is not None or dur < 300) if dur > 1 or not p.dwidth else None
            if img is None and p.dwidth:
                raw = frame(0, job.get("w", 560)); img = raw
            if img is not None:
                # A black frame makes a poor poster: look a little further on.
                if t is None:
                    for k in (.34, .5):
                        g = img.scaled(8, 8).convertToFormat(QImage.Format.Format_Grayscale8)
                        if sum(g.pixelColor(x, y).red() for x in range(8) for y in range(8)) / 64 > 22:
                            break
                        img = frame(dur * k, job.get("w", 560)) or img
                save(img, key, name, q=88)
                say(ev="poster", key=key, name=name, dur=dur); return
            say(ev="poster", key=key, name="", dur=dur); return
        say(ev="poster", key=key, name="", dur=0)

    posters, cur = [], None
    while True:
        try:
            while True:
                m = inbox.get(block=not posters and cur is None)
                if m["job"] == "story":
                    cur = story(m)
                elif m["job"] == "poster":
                    posters.append(m)
                elif m["job"] == "stop":
                    cur = None; p.command("stop"); state["loaded"] = None
                if inbox.empty():
                    break
        except queue.Empty:
            pass
        try:
            urgent = [x for x in posters if x.get("urgent")]
            if urgent or (posters and cur is None):
                j = (urgent or posters)[-1] if urgent else posters[0]
                posters.remove(j); poster(j)
            elif cur is not None:
                try:
                    next(cur)
                except StopIteration:
                    cur = None
        except Exception as e:  # one unreadable file must not stop the rest
            print("worker:", repr(e), file=sys.stderr); state["loaded"] = None
