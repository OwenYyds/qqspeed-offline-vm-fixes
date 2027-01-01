#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <wchar.h>

typedef LONG NTSTATUS;
typedef NTSTATUS (WINAPI *PFN_NtSuspendProcess)(HANDLE);
typedef NTSTATUS (WINAPI *PFN_NtResumeProcess)(HANDLE);

static FILE* g_log;
static void logmsg(const char* fmt, ...) {
    va_list ap; va_start(ap, fmt);
    if (g_log) { vfprintf(g_log, fmt, ap); fprintf(g_log, "\n"); fflush(g_log); }
    va_end(ap);
}
static DWORD find_pid(const wchar_t* name) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32W pe; pe.dwSize = sizeof(pe);
    DWORD pid = 0;
    if (Process32FirstW(snap, &pe)) {
        do { if (_wcsicmp(pe.szExeFile, name) == 0) { pid = pe.th32ProcessID; break; } } while (Process32NextW(snap, &pe));
    }
    CloseHandle(snap);
    return pid;
}
static int proc_has_module(DWORD pid, const wchar_t* modname) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, pid);
    if (snap == INVALID_HANDLE_VALUE) return 0;
    MODULEENTRY32W me; me.dwSize = sizeof(me);
    int found = 0;
    if (Module32FirstW(snap, &me)) {
        do { if (_wcsicmp(me.szModule, modname) == 0) { found = 1; break; } } while (Module32NextW(snap, &me));
    }
    CloseHandle(snap);
    return found;
}

int wmain(int argc, wchar_t** argv) {
    g_log = _wfopen(L"C:\\Windows\\Temp\\ace_delay.log", L"w");
    HMODULE nt = GetModuleHandleW(L"ntdll.dll");
    PFN_NtSuspendProcess pSusp = (PFN_NtSuspendProcess)(void*)GetProcAddress(nt, "NtSuspendProcess");
    PFN_NtResumeProcess pRes = (PFN_NtResumeProcess)(void*)GetProcAddress(nt, "NtResumeProcess");
    logmsg("ace_delay start susp=%p res=%p", pSusp, pRes);
    const wchar_t* helper = L"ACE-Helper.exe";
    const wchar_t* base64 = L"ACE-Base64.dll";
    const wchar_t* pipe48 = L"\\\\.\\pipe\\48f60068-ab37-487d-af8c-f97226f0690c";
    DWORD helper_pid = 0; DWORD t0 = GetTickCount();
    while (GetTickCount() - t0 < 30000) {
        helper_pid = find_pid(helper);
        if (helper_pid) break;
        Sleep(3);
    }
    if (!helper_pid) { logmsg("helper not found in 30s"); return 1; }
    logmsg("helper found pid=%lu at +%lums", (unsigned long)helper_pid, (unsigned long)(GetTickCount() - t0));
    HANDLE hp = OpenProcess(PROCESS_SUSPEND_RESUME | PROCESS_QUERY_LIMITED_INFORMATION, FALSE, helper_pid);
    if (!hp) { logmsg("OpenProcess helper failed err=%lu", (unsigned long)GetLastError()); return 2; }
    if (pSusp) pSusp(hp);
    logmsg("helper suspended at +%lums", (unsigned long)(GetTickCount() - t0));
    // wait until GameApp has ACE-Base64.dll loaded AND pipe 48f6 exists (or timeout)
    DWORD wait_start = GetTickCount();
    DWORD base_time = 0;
    int base_seen = 0, pipe_seen = 0;
    while (GetTickCount() - wait_start < 12000) {
        DWORD ga = find_pid(L"GameApp.exe");
        if (ga && !base_seen && proc_has_module(ga, base64)) { base_seen = 1; base_time = GetTickCount(); logmsg("GameApp pid=%lu has ACE-Base64.dll at +%lums", (unsigned long)ga, (unsigned long)(base_time - t0)); }
        if (!pipe_seen) {
            SetLastError(0);
            BOOL wp = WaitNamedPipeW(pipe48, 0);
            DWORD we = GetLastError();
            if (wp || we == ERROR_PIPE_BUSY) { pipe_seen = 1; logmsg("pipe48 exists at +%lums wp=%d err=%lu", (unsigned long)(GetTickCount() - t0), (int)wp, (unsigned long)we); }
        }
        if (pipe_seen && base_seen) break;
        if (base_seen && GetTickCount() - base_time > 8000) break;
        Sleep(10);
    }
    logmsg("resume helper at +%lums base_seen=%d pipe_seen=%d", (unsigned long)(GetTickCount() - t0), base_seen, pipe_seen);
    if (pRes) pRes(hp);
    CloseHandle(hp);
    logmsg("ace_delay done");
    if (g_log) fclose(g_log);
    return 0;
}
