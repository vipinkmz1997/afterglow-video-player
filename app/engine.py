"""libmpv, and how its frames reach the Qt Quick scene."""
import ctypes, os, sys

if sys.platform == "win32":
    _here = os.path.dirname(os.path.abspath(__file__))
    for _d in (os.path.join(os.path.dirname(_here), "runtime"), _here):
        if os.path.isfile(os.path.join(_d, "libmpv-2.dll")):
            os.environ["PATH"] = _d + os.pathsep + os.environ.get("PATH", "")
import mpv
from PySide6.QtCore import QSize, Signal, Slot, Qt
from PySide6.QtGui import QOpenGLContext
from PySide6.QtOpenGL import QOpenGLFramebufferObject, QOpenGLFramebufferObjectFormat
from shiboken6 import Shiboken
from PySide6.QtQuick import QQuickFramebufferObject, QQuickOpenGLUtils

LIVE = {"player": None, "item": None, "ctx": None}


@mpv.MpvGlGetProcAddressFn
def _proc(_ctx, name):
    gl = QOpenGLContext.currentContext()
    return int(gl.getProcAddress(name)) if gl else 0


class _Renderer(QQuickFramebufferObject.Renderer):
    def createFramebufferObject(self, size: QSize):
        if LIVE["ctx"] is None:
            ctx = mpv.MpvRenderContext(LIVE["player"], "opengl", opengl_init_params={"get_proc_address": _proc})
            ctx.update_cb = _wake
            LIVE["ctx"] = ctx
            gpu = str(QOpenGLContext.currentContext().functions().glGetString(0x1F01))
            LIVE["software"] = any(x in gpu.lower() for x in ("llvmpipe", "softpipe", "gdi generic", "basic render"))
            print("graphics:", gpu)
            LIVE["item"].ready.emit()
        # Qt owns and has already deleted the previous one: forget it without freeing it again.
        if getattr(self, "fbo", None) is not None:
            Shiboken.invalidate(self.fbo)
        self.fbo = QOpenGLFramebufferObject(size, QOpenGLFramebufferObjectFormat())
        return self.fbo

    def render(self):
        fbo = self.fbo
        QQuickOpenGLUtils.resetOpenGLState()  # mpv expects a clean slate; Qt leaves scissor and blend set
        s = fbo.size()
        LIVE["ctx"].render(flip_y=False, block_for_target_time=False,
                           opengl_fbo={"w": s.width(), "h": s.height(), "fbo": fbo.handle()})
        QQuickOpenGLUtils.resetOpenGLState()


def _wake():
    # Called on an mpv thread: hop to the GUI thread, which schedules the next vsync.
    item = LIVE["item"]
    if item is not None:
        item.frame.emit()


class VideoSurface(QQuickFramebufferObject):
    frame = Signal()
    ready = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        LIVE["item"] = self
        self.frame.connect(self._frame, Qt.ConnectionType.QueuedConnection)

    @Slot()
    def _frame(self):
        self.update()

    def createRenderer(self):
        self._r = _Renderer()
        return self._r


def make_player(log=None):
    opts = dict(vo="libmpv", hwdec="auto-safe", keep_open="yes", idle="yes", osc="no", osd_level=0, input_default_bindings="no",
                terminal="no", ytdl="no", config="no", audio_client_name="Afterglow",
                sub_auto="fuzzy", audio_file_auto="no", sub_file_paths="subs:Subs:subtitles:Subtitles",
                volume_max=150, hr_seek="yes", hr_seek_framedrop="yes", cache="auto", demuxer_max_bytes="300MiB", demuxer_max_back_bytes="100MiB",
                audio_pitch_correction="yes", sub_font="Segoe UI Semibold" if sys.platform == "win32" else "sans-serif",
                sub_font_size=34, sub_border_size=2.2, sub_shadow_offset=1, sub_color="#FFFFFFFF", sub_border_color="#C0101018", sub_margin_y=34,
                screenshot_format="png", scale="spline36", cscale="spline36", dscale="mitchell", correct_downscaling="yes",
                dither_depth="auto", hdr_compute_peak="no", deband="yes", deband_iterations=1, deband_range=14, deband_grain=6)
    if os.environ.get("AFTERGLOW_AO"): opts["ao"] = os.environ["AFTERGLOW_AO"]
    p = mpv.MPV(log_handler=log, loglevel="warn" if log else None, **opts)
    LIVE["player"] = p
    return p


# --- software rendering, used by the thumbnail worker -----------------------------------------
class SoftRender:
    """Small RGB frames from a second player that never touches the GPU or the UI process."""

    def __init__(self, player):
        self.ctx = mpv.MpvRenderContext(player, "sw")
        self.ctx.update_cb = lambda: None

    def grab(self, w, h):
        stride = (w * 4 + 63) & ~63
        raw = ctypes.create_string_buffer(stride * h + 64)
        off = -ctypes.addressof(raw) % 64
        size, st, fmt = (ctypes.c_int * 2)(w, h), ctypes.c_size_t(stride), ctypes.c_char_p(b"bgr0")
        no = ctypes.c_int(0)
        P = mpv.MpvRenderParam
        arr = (P * 6)()
        for i, (t, v) in enumerate([(17, ctypes.cast(size, ctypes.c_void_p)), (18, ctypes.cast(fmt, ctypes.c_void_p)),
                                    (19, ctypes.cast(ctypes.pointer(st), ctypes.c_void_p)),
                                    (20, ctypes.c_void_p(ctypes.addressof(raw) + off)),
                                    (12, ctypes.cast(ctypes.pointer(no), ctypes.c_void_p)), (0, None)]):
            arr[i].type_id, arr[i].data = t, v
        self.ctx.update()
        mpv._mpv_render_context_render(self.ctx.handle, arr)
        return raw, off, stride
