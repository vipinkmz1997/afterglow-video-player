// Afterglow.exe: starts the bundled runtime inside this process, so Windows sees one app with one icon.
#include <windows.h>
#include <stdlib.h>
#include <shellapi.h>
typedef int (*Main)(int, wchar_t **);
int WINAPI wWinMain(HINSTANCE a, HINSTANCE b, PWSTR c, int d) {
    static wchar_t exe[32768], dir[32768], buf[32768];
    GetModuleFileNameW(0, exe, 32768); wcscpy(dir, exe); *wcsrchr(dir, L'\\') = 0;
    wcscpy(buf, dir); wcscat(buf, L"\\runtime"); SetDllDirectoryW(buf);
    wcscat(buf, L"\\python312.dll");
    HMODULE m = LoadLibraryExW(buf, 0, LOAD_WITH_ALTERED_SEARCH_PATH);
    Main run = m ? (Main)(void *)GetProcAddress(m, "Py_Main") : 0;
    if (!run) { MessageBoxW(0, L"Some of Afterglow's files are missing. Install it again to fix this.", L"Afterglow", MB_ICONERROR); return 1; }
    // Whatever started us may have handed over broken standard streams, which Python refuses. Give it quiet ones.
    // The worker keeps its real pipes.
    HMODULE crt = GetModuleHandleW(L"ucrtbase.dll");
    if (crt && !wcsstr(GetCommandLineW(), L"--worker")) {
        int (*op)(const wchar_t *, int, ...) = (void *)GetProcAddress(crt, "_wopen");
        int (*dup)(int, int) = (void *)GetProcAddress(crt, "_dup2");
        if (op && dup) { int f = op(L"NUL", 2); if (f >= 0) for (int i = 0; i < 3; i++) if (i != f) dup(f, i); }
    }
    int n; wchar_t **v = CommandLineToArgvW(GetCommandLineW(), &n);
    wchar_t **args = calloc(n + 3, sizeof *args); static wchar_t script[32768];
    wcscpy(script, dir); wcscat(script, L"\\app\\main.pyc");
    args[0] = exe; args[1] = script; for (int i = 1; i < n; i++) args[i + 1] = v[i];
    return run(n + 1, args);
}
