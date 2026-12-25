"""Turn release-style file names into readable titles, and sort them the way people do."""
import os, re

VIDEO = set("mkv mp4 m4v mov avi webm wmv flv ts m2ts mts mpg mpeg vob ogv 3gp divx rmvb asf f4v mxf y4m".split())
AUDIO = set("mp3 flac wav m4a aac ogg opus wma aiff aif alac ape wv mka dsf ac3 dts".split())
SUBS = set("srt ass ssa vtt sub idx sup smi lrc ttml".split())

_TAGS = re.compile(r"(?i)[\s\[(](2160p|1440p|1080[pi]|720p|576p|480p|4k|uhd|hdr10?\+?|dv|blu-?ray|b[dr]rip|web-?dl|web-?rip|hdtv|dvd-?rip|remux|x26[45]|h\.?26[45]|hevc|avc|av1|10bit|8bit|aac|ddp?5|dts|truehd|atmos|proper|repack|extended|unrated|multi|dual[ -]audio|nf|amzn|dsnp|hmax)\b.*$")
_EP = re.compile(r"(?i)^(.*?)[\s\-]*\bs(\d{1,2})[\s.]?e(\d{1,3})\b[\s\-]*(.*)$")


def ext(p):
    return os.path.splitext(p)[1][1:].lower()


def is_media(p):
    return ext(p) in VIDEO or ext(p) in AUDIO


def pretty(path):
    """-> (title, detail)"""
    if "://" in path:
        tail = path.split("?")[0].rstrip("/").split("/")[-1]
        return (tail or path, path.split("/")[2])
    s = os.path.splitext(os.path.basename(path))[0]
    if ext(path) in AUDIO:
        s = re.sub(r"^\d{1,3}[\s.\-_]+(?=\D)", "", s)
    if " " not in s:
        s = s.replace("_", " ").replace(".", " ")
    s = _TAGS.sub("", " " + s).strip(" -[](){}")
    m = _EP.match(s)
    if m and m.group(1).strip():
        d = f"Season {int(m.group(2))}, episode {int(m.group(3))}"
        rest = m.group(4).strip(" -")
        return m.group(1).strip(" -"), d + (f": {rest}" if rest else "")
    m = re.match(r"^(.+?)[\s(\[]+((?:19|20)\d\d)[)\]]?$", s)
    if m:
        return m.group(1).strip(" -(["), m.group(2)
    return (s or os.path.basename(path)), ""


def natural(p):
    return [(1, int(x), "") if x.isdigit() else (0, 0, x.lower()) for x in re.split(r"(\d+)", os.path.basename(p)) if x]


def siblings(path):
    """Every file of the same kind in the folder, in natural order."""
    d = os.path.dirname(path)
    kind = AUDIO if ext(path) in AUDIO else VIDEO
    try:
        with os.scandir(d) as it:
            out = [e.path for e in it if ext(e.name) in kind and not e.name.startswith(".")]
    except OSError:
        out = []
    if path not in out:
        out.append(path)
    return sorted(out, key=natural)


def walk(folder, limit=3000):
    out, stack = [], [(folder, 0)]
    while stack and len(out) < limit:
        d, depth = stack.pop()
        try:
            with os.scandir(d) as it:
                for e in it:
                    if e.name.startswith((".", "$")):
                        continue
                    if e.is_dir(follow_symlinks=False):
                        if depth < 5:
                            stack.append((e.path, depth + 1))
                    elif ext(e.name) in VIDEO:
                        out.append(e.path)
        except OSError:
            pass
    return out
