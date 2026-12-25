"""Subtitle lines on their way from the player to the screen: styling the player reports becomes the few tags Text understands."""
import re

BLOCK = re.compile(r"\{([^}]*)\}")
SWITCH = re.compile(r"\\(?:([ibu])(\d+)|1?c&H([0-9a-fA-F]{1,8})&?|(1?c|r)(?![\w&])|an(\d)|(p)(\d+))")
PICTURES = {"hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle", "xsub", "dvb_teletext", "arib_caption"}


def drawn_here(codec, header):
    """Whether this app draws the track itself. Picture subtitles, and tracks styled with several designs, stay with the player."""
    codec = (codec or "").lower()
    if not codec or codec in PICTURES: return False
    if codec in ("ass", "ssa"): return len(re.findall(r"^\s*Style\s*:", header or "", re.M)) <= 1
    return True


def _safe(t):
    return t.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\\h", "&nbsp;")


def markup(raw):
    """(coloured text, the same without colours for its outline, belongs at the top)"""
    out, dark, top = [], [], False
    now = {"i": False, "b": False, "u": False, "c": ""}; drawing = False
    def say(t):
        if drawing or not t: return
        t = _safe(t)
        for k in "ibu":
            if now[k]: t = f"<{k}>{t}</{k}>"
        dark.append(t); out.append(f'<font color="#{now["c"]}">{t}</font>' if now["c"] else t)
    lines = re.sub(r"\\N|\\n|\r\n?|\n", "\n", raw or "").strip("\n").split("\n")
    for n, line in enumerate(lines):
        if n: out.append("<br>"); dark.append("<br>")
        at = 0
        for m in BLOCK.finditer(line):
            say(line[at:m.start()]); at = m.end()
            for k, v, colour, plain, an, p, pv in SWITCH.findall(m.group(1)):
                if k: now[k] = v != "0"
                elif colour: c = colour.zfill(6)[-6:]; now["c"] = c[4:] + c[2:4] + c[:2]; now["c"] = "" if now["c"].lower() == "ffffff" else now["c"]
                elif plain == "r": now.update(i=False, b=False, u=False, c="")
                elif plain: now["c"] = ""
                elif an: top = an in "789"
                elif p: drawing = pv != "0"
        say(line[at:])
    done = "".join(dark)
    return ("", "", False) if not re.sub(r"<[^>]*>|&nbsp;|\s", "", done) else ("".join(out), done, top)
