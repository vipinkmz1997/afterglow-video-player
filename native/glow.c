// Window behaviour that Qt leaves to the platform: a borderless window that still snaps, resizes, animates and casts a shadow.
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <windowsx.h>
#include <commctrl.h>
#include <dwmapi.h>
#include <shlobj.h>
#define API __declspec(dllexport)
#define FULL L"AfterglowFull"

static int edge(HWND h) { UINT d = GetDpiForWindow(h); return GetSystemMetricsForDpi(SM_CXSIZEFRAME, d) + GetSystemMetricsForDpi(SM_CXPADDEDBORDER, d); }

static void screen(HWND h, RECT *r) {
    MONITORINFO mi = { sizeof mi }; GetMonitorInfoW(MonitorFromWindow(h, MONITOR_DEFAULTTONEAREST), &mi);
    *r = mi.rcMonitor; r->bottom++;
}

static LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l, UINT_PTR id, DWORD_PTR ref) {
    switch (m) {
    case WM_NCCALCSIZE:
        if (w) return 0;   // the whole window is ours: client area and window are always the same rectangle
        break;
    case WM_GETMINMAXINFO: {
        // Maximised means exactly the work area. Keeping client and window equal is what stops Qt from adding a frame offset.
        LRESULT r = DefSubclassProc(h, m, w, l);
        MINMAXINFO *i = (MINMAXINFO *)l; MONITORINFO mi = { sizeof mi };
        if (GetMonitorInfoW(MonitorFromWindow(h, MONITOR_DEFAULTTONEAREST), &mi)) {
            i->ptMaxPosition.x = mi.rcWork.left - mi.rcMonitor.left; i->ptMaxPosition.y = mi.rcWork.top - mi.rcMonitor.top;
            i->ptMaxSize.x = mi.rcWork.right - mi.rcWork.left; i->ptMaxSize.y = mi.rcWork.bottom - mi.rcWork.top;
            if (EqualRect(&mi.rcWork, &mi.rcMonitor)) i->ptMaxSize.y--;   // an auto-hidden taskbar needs one pixel to come back through
        }
        if (GetPropW(h, FULL)) {   // coming back from the taskbar while in full screen
            RECT f; screen(h, &f); i->ptMaxPosition.x = i->ptMaxPosition.y = 0; i->ptMaxSize.x = f.right - f.left; i->ptMaxSize.y = f.bottom - f.top;
        }
        return r;
    }
    case WM_NCACTIVATE: return DefWindowProcW(h, m, w, -1);   // no classic caption repaint
    case WM_NCHITTEST:
        if (!IsZoomed(h) && !GetPropW(h, FULL)) {
            RECT r; GetWindowRect(h, &r); int e = edge(h), x = GET_X_LPARAM(l), y = GET_Y_LPARAM(l);
            int L = x < r.left + e, R = x >= r.right - e, T = y < r.top + e * 2 / 3, B = y >= r.bottom - e;
            if (T) return L ? HTTOPLEFT : R ? HTTOPRIGHT : HTTOP;
            if (B) return L ? HTBOTTOMLEFT : R ? HTBOTTOMRIGHT : HTBOTTOM;
            if (L) return HTLEFT;
            if (R) return HTRIGHT;
        }
        return HTCLIENT;
    case WM_NCDESTROY: RemoveWindowSubclass(h, proc, 1); break;
    }
    return DefSubclassProc(h, m, w, l);
}

static void style(HWND h) {
    LONG_PTR s = GetWindowLongPtrW(h, GWL_STYLE);
    s = (s & ~(LONG_PTR)WS_POPUP) | WS_CAPTION | WS_THICKFRAME | WS_MINIMIZEBOX | WS_MAXIMIZEBOX | WS_SYSMENU;
    SetWindowLongPtrW(h, GWL_STYLE, s);
    SetWindowPos(h, 0, 0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE);
}

API void glow_attach(HWND h) {
    SetWindowSubclass(h, proc, 1, 0);
    style(h);
    BOOL dark = TRUE; DwmSetWindowAttribute(h, 20, &dark, sizeof dark);
    int round = 2; DwmSetWindowAttribute(h, 33, &round, sizeof round);
    COLORREF none = 0xFFFFFFFE; DwmSetWindowAttribute(h, 34, &none, sizeof none);
}
// Full screen is done here and not by Qt. An OpenGL window that covers a screen exactly is switched by some graphics drivers
// into exclusive full screen, where Intel's drops to a few frames a second and flickers. One extra row below the screen keeps
// it an ordinary composited window. Qt would take a window of that size for a normal one and lose track of its state.
API void glow_fullscreen(HWND h, int on) {
    static WINDOWPLACEMENT was; static RECT back;
    if (!on == !GetPropW(h, FULL)) return;
    LONG_PTR s = GetWindowLongPtrW(h, GWL_STYLE), frame = WS_CAPTION | WS_THICKFRAME; RECT r; int zoomed = 0;
    if (on) {
        was.length = sizeof was; GetWindowPlacement(h, &was); GetWindowRect(h, &back); screen(h, &r); SetPropW(h, FULL, (HANDLE)1);
        s &= ~(frame | WS_MAXIMIZE);   // a maximised window would be held to the size of the screen
    } else { RemovePropW(h, FULL); r = back; s |= frame; zoomed = was.showCmd == SW_SHOWMAXIMIZED; }
    int corners = on ? 1 : 2; DwmSetWindowAttribute(h, 33, &corners, sizeof corners);
    SetWindowLongPtrW(h, GWL_STYLE, s);
    SetWindowPos(h, HWND_TOP, r.left, r.top, r.right - r.left, r.bottom - r.top, SWP_FRAMECHANGED | SWP_NOOWNERZORDER);
    if (zoomed) SetWindowPlacement(h, &was);
}
API void glow_topmost(HWND h, int on) { SetWindowPos(h, on ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE); }
API void glow_awake(int on) { SetThreadExecutionState(ES_CONTINUOUS | (on ? ES_DISPLAY_REQUIRED | ES_SYSTEM_REQUIRED : 0)); }
API void glow_front(HWND h) { if (IsIconic(h)) ShowWindow(h, SW_RESTORE); SetForegroundWindow(h); }
API void glow_reveal(const wchar_t *p) { PIDLIST_ABSOLUTE i = ILCreateFromPathW(p); if (i) { SHOpenFolderAndSelectItems(i, 0, 0, 0); ILFree(i); } }
