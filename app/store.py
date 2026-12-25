"""Settings, watch history and the picture cache on disk."""
import hashlib, json, os, sys, time


def data_dir():
    if os.environ.get("AFTERGLOW_DATA"):
        d = os.environ["AFTERGLOW_DATA"]
    elif sys.platform == "win32":
        d = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "Afterglow")
    else:
        d = os.path.join(os.path.expanduser("~"), ".local", "share", "afterglow")
    os.makedirs(os.path.join(d, "cache"), exist_ok=True)
    return d


DIR = data_dir()
CACHE = os.path.join(DIR, "cache")


def key_for(path):
    try:
        st = os.stat(path)
        raw = f"{os.path.normcase(path)}|{st.st_size}|{int(st.st_mtime)}"
    except OSError:
        raw = path
    return hashlib.sha1(raw.encode("utf-8", "surrogatepass")).hexdigest()[:16]


def cache(key, *more):
    return os.path.join(CACHE, key, *more)


DEFAULTS = {"volume": 100, "mute": False, "ambient": True, "quality": True, "night": False, "voice": False,
            "subScale": 100, "subX": 50, "subY": 100, "autoplay": True, "loop": "off", "folders": [], "skip": 10,
            "w": 1280, "h": 760, "maximized": False}


class Store:
    def __init__(self):
        self.file = os.path.join(DIR, "state.json")
        self.settings, self.history = dict(DEFAULTS), {}
        try:
            with open(self.file, encoding="utf-8") as f:
                d = json.load(f)
            self.settings.update({k: v for k, v in d.get("settings", {}).items() if k in DEFAULTS})
            self.history = d.get("history", {})
        except (OSError, ValueError):
            pass

    def save(self):
        if len(self.history) > 400:
            keep = sorted(self.history, key=lambda k: self.history[k].get("last", 0))[-300:]
            self.history = {k: self.history[k] for k in keep}
        tmp = self.file + ".tmp"
        try:
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump({"settings": self.settings, "history": self.history}, f, ensure_ascii=False)
            os.replace(tmp, self.file)
        except OSError:
            pass

    def note(self, path, pos, dur, key):
        done = dur > 0 and pos > dur - max(8, min(dur * .04, 240))
        self.history[path] = {"pos": 0 if done else pos, "dur": dur, "last": time.time(), "key": key, "done": done}

    def resume_at(self, path):
        h = self.history.get(path)
        return h["pos"] if h and h.get("pos", 0) > 10 and h.get("dur", 0) > 60 else 0
