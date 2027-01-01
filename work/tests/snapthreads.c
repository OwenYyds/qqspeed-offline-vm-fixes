// Snapshot all threads of the current process: TEB, stack, module of RIP.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <tlhelp32.h>
#include <psapi.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include <winternl.h>
#include <dbghelp.h>

static FILE *g_f;
static void s_log(const char *fmt, ...) {
    char buf[1024]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof(buf), fmt, ap); va_end(ap);
    if (g_f) { fprintf(g_f, "%s\n", buf); fflush(g_f); }
}
static const char* mod_of(void *addr, ULONG64 *off) {
    static char name[128];
    HMODULE mods[1024]; DWORD need = 0;
    if (!EnumProcessModules(GetCurrentProcess(), mods, sizeof(mods), &need)) { *off = 0; return "?"; }
    int n = need / sizeof(HMODULE);
    HMODULE best = NULL;
    for (int i = 0; i < n; i++) { MODULEINFO mi; if (GetModuleInformation(GetCurrentProcess(), mods[i], &mi, sizeof(mi))) { char *b = (char*)mi.lpBaseOfDll; if ((char*)addr >= b && (char*)addr < b + mi.SizeOfImage) { best = mods[i]; } } }
    if (!best) { *off = 0; return "?"; }
    MODULEINFO mi; GetModuleInformation(GetCurrentProcess(), best, &mi, sizeof(mi));
    char full[MAX_PATH]; GetModuleFileNameA(best, full, MAX_PATH);
    char *p = strrchr(full, '\\'); snprintf(name, sizeof(name), "%s", p ? p + 1 : full);
    *off = (ULONG64)((char*)addr - (char*)mi.lpBaseOfDll);
    return name;
}

static void snap_now(void) {
    DWORD cur = GetCurrentThreadId();
    s_log("=== SNAPSHOT self_tid=%lu tick=%lu", cur, GetTickCount());
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    if (snap == INVALID_HANDLE_VALUE) { s_log("snapshot fail %lu", GetLastError()); return; }
    THREADENTRY32 te; te.dwSize = sizeof(te);
    DWORD mypid = GetCurrentProcessId();
    if (Thread32First(snap, &te)) {
        do {
            if (te.th32OwnerProcessID != mypid) continue;
            if (te.th32ThreadID == cur) continue;
            HANDLE th = OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, FALSE, te.th32ThreadID);
            if (!th) { s_log("tid=%lu OpenThread fail %lu", te.th32ThreadID, GetLastError()); continue; }
            if (SuspendThread(th) == (DWORD)-1) { s_log("tid=%lu SuspendThread fail %lu", te.th32ThreadID, GetLastError()); CloseHandle(th); continue; }
            CONTEXT c; memset(&c, 0, sizeof(c)); c.ContextFlags = CONTEXT_FULL;
            if (!GetThreadContext(th, &c)) { s_log("tid=%lu GetThreadContext fail %lu", te.th32ThreadID, GetLastError()); ResumeThread(th); CloseHandle(th); continue; }
            ULONG64 off = 0; const char *mn = mod_of((void*)c.Rip, &off);
            s_log("TID %lu rip=%s+0x%llx rsp=%016llx rbp=%016llx rax=%016llx rcx=%016llx rdx=%016llx r8=%016llx r9=%016llx", te.th32ThreadID, mn, off, c.Rsp, c.Rbp, c.Rax, c.Rcx, c.Rdx, c.R8, c.R9);
            // stack scan
            ULONG64 sp = (ULONG64)c.Rsp;
            if (sp > 0x10000) {
                ULONG64 stack[64];
                SIZE_T rd = 0;
                if (ReadProcessMemory(GetCurrentProcess(), (void*)sp, stack, sizeof(stack), &rd)) {
                    DWORD gsbase = 0;
                    for (int i = 0; i < (int)(rd / 8); i++) {
                        ULONG64 v = stack[i];
                        ULONG64 o2 = 0; const char *m2 = mod_of((void*)v, &o2);
                        const char *tag = NULL;
                        if (!strcmp(m2, "ntdll.dll") && (o2 == 0x1230 || o2 == 0x120c || o2 == 0x1210)) tag = (o2 == 0x1230) ? "NtWaitForWorkViaWorkerFactory" : "NtWaitForSingleObject?";
                        if (!strcmp(m2, "KERNELBASE.dll") && (o2 == 0x12250 || o2 == 0x176c0)) tag = "WaitForSingleObject?";
                        if (!strcmp(m2, "ntdll.dll") && o2 == 0x10afb0) tag = "RtlUserThreadStart";
                        if (tag || (!strcmp(m2, "Top-Kart.dll")) || (!strcmp(m2, "GameAppBase.dll")) || (!strcmp(m2, "d3d9.dll")) || (!strcmp(m2, "prl_umdd.dll")))
                            s_log("    stk[%d]=%016llx %s+0x%llx %s", i, v, m2, o2, tag ? tag : "");
                    }
                } else s_log("    stack ReadProcessMemory fail %lu", GetLastError());
            }
            ResumeThread(th);
            CloseHandle(th);
        } while (Thread32Next(snap, &te));
    }
    CloseHandle(snap);
}

static DWORD WINAPI snap_worker(LPVOID p) {
    (void)p;
    for (int round = 0; round < 6; round++) {
        Sleep(10000);
        g_f = fopen("C:\\Windows\\Temp\\snap.log", round == 0 ? "wb" : "ab");
        if (!g_f) return 0;
        s_log("=== ROUND %d after_inject_ms=%d", round, (round + 1) * 10000);
        snap_now();
        fclose(g_f); g_f = NULL;
    }
    return 0;
}

void snap_start(void) {
    HANDLE th = CreateThread(NULL, 0, snap_worker, NULL, 0, NULL);
    if (th) CloseHandle(th);
}
