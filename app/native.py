"""The few things only Windows can do. Every call is a no-op elsewhere."""
import ctypes, os, sys

_dll = None
if sys.platform == "win32":
    try:
        _dll = ctypes.CDLL(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "runtime", "glow.dll"))
        for f, a in (("glow_attach", [ctypes.c_void_p]), ("glow_fullscreen", [ctypes.c_void_p, ctypes.c_int]),
                     ("glow_topmost", [ctypes.c_void_p, ctypes.c_int]), ("glow_awake", [ctypes.c_int]), ("glow_front", [ctypes.c_void_p]),
                     ("glow_reveal", [ctypes.c_wchar_p])):
            getattr(_dll, f).argtypes = a
    except OSError:
        _dll = None


def attach(win):
    if _dll: _dll.glow_attach(int(win.winId()))


def fullscreen(win, on):
    """True when done here; False leaves it to Qt."""
    if _dll: _dll.glow_fullscreen(int(win.winId()), int(on))
    return bool(_dll)


def topmost(win, on):
    if _dll: _dll.glow_topmost(int(win.winId()), int(on))


def awake(on):
    if _dll: _dll.glow_awake(int(on))


def front(win):
    if _dll: _dll.glow_front(int(win.winId()))


def reveal(path):
    if _dll: _dll.glow_reveal(path.replace("/", "\\"))


def let_others_front():
    if sys.platform == "win32": ctypes.windll.user32.AllowSetForegroundWindow(ctypes.c_uint(-1 & 0xFFFFFFFF))
