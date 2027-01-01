#include <windows.h>
#include <stdio.h>

static SERVICE_STATUS_HANDLE g_hStatus = NULL;
static SERVICE_STATUS g_status;
static HANDLE g_evStop = NULL;

static void logline(const char *s) {
    HANDLE h = CreateFileW(L"C:\\Windows\\Temp\\fakeace.log", FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h != INVALID_HANDLE_VALUE) {
        char buf[512];
        int n = snprintf(buf, sizeof(buf), "[%lu] %s\r\n", (unsigned long)GetCurrentThreadId(), s);
        DWORD w = 0; WriteFile(h, buf, (DWORD)n, &w, NULL); CloseHandle(h);
    }
}

static void slog(const char *fmt, ...) {
    char b[400]; va_list ap; va_start(ap, fmt); vsnprintf(b, sizeof(b), fmt, ap); va_end(ap);
    logline(b);
}

static DWORD WINAPI Handler(DWORD c, DWORD e, LPVOID p, LPVOID q) {
    (void)e; (void)p; (void)q;
    slog("Handler ctrl=%lu", (unsigned long)c);
    if (c == SERVICE_CONTROL_STOP || c == SERVICE_CONTROL_SHUTDOWN) {
        g_status.dwCurrentState = SERVICE_STOP_PENDING;
        g_status.dwWaitHint = 3000;
        SetServiceStatus(g_hStatus, &g_status);
        if (g_evStop) SetEvent(g_evStop);
    } else if (c == SERVICE_CONTROL_INTERROGATE) {
        SetServiceStatus(g_hStatus, &g_status);
    }
    return 0;
}

static VOID WINAPI ServiceMain(DWORD argc, LPWSTR *argv) {
    slog("ServiceMain argc=%lu", (unsigned long)argc);
    for (DWORD i = 0; i < argc && i < 8; i++) slog("  argv[%lu]=%ls", (unsigned long)i, argv[i] ? argv[i] : L"(null)");
    g_evStop = CreateEventW(NULL, TRUE, FALSE, NULL);
    g_hStatus = RegisterServiceCtrlHandlerExW(L"AntiCheatExpert Protection", Handler, NULL);
    if (!g_hStatus) { slog("RegisterServiceCtrlHandlerExW failed err=%lu", (unsigned long)GetLastError()); return; }
    ZeroMemory(&g_status, sizeof(g_status));
    g_status.dwServiceType = SERVICE_WIN32_OWN_PROCESS;
    g_status.dwCurrentState = SERVICE_START_PENDING;
    g_status.dwControlsAccepted = 0;
    g_status.dwWin32ExitCode = 0;
    g_status.dwCheckPoint = 1;
    g_status.dwWaitHint = 3000;
    SetServiceStatus(g_hStatus, &g_status);
    Sleep(300);
    g_status.dwCurrentState = SERVICE_RUNNING;
    g_status.dwControlsAccepted = SERVICE_ACCEPT_STOP | SERVICE_ACCEPT_SHUTDOWN;
    g_status.dwCheckPoint = 0;
    g_status.dwWaitHint = 0;
    if (!SetServiceStatus(g_hStatus, &g_status)) slog("SetServiceStatus RUNNING failed err=%lu", (unsigned long)GetLastError());
    else slog("RUNNING");
    WaitForSingleObject(g_evStop, INFINITE);
    g_status.dwCurrentState = SERVICE_STOP_PENDING;
    SetServiceStatus(g_hStatus, &g_status);
    Sleep(200);
    g_status.dwCurrentState = SERVICE_STOPPED;
    g_status.dwWin32ExitCode = 0;
    SetServiceStatus(g_hStatus, &g_status);
    slog("STOPPED");
}

int main(void) {
    logline("main enter");
    SERVICE_TABLE_ENTRYW tbl[] = {
        { L"AntiCheatExpert Protection", ServiceMain },
        { NULL, NULL }
    };
    if (!StartServiceCtrlDispatcherW(tbl)) slog("StartServiceCtrlDispatcherW failed err=%lu", (unsigned long)GetLastError());
    logline("main exit");
    return 0;
}
