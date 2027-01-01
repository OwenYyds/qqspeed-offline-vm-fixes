#include <windows.h>
#include <winver.h>
#include "MinHook.h"
#include <stdio.h>
#include <stdarg.h>

static HMODULE g_real = NULL;
static CRITICAL_SECTION g_cs;
static int g_cs_init = 0;
static HMODULE g_adv = NULL;
static HMODULE g_k32 = NULL;
static HMODULE g_nt = NULL;
static HANDLE g_log = INVALID_HANDLE_VALUE;
static HANDLE g_pipe99 = NULL;
static int g_ready = 0;

typedef struct { SC_HANDLE h; wchar_t name[128]; DWORD type; } SvcTrack;
static SvcTrack g_svc[32];

static void logline(const char* s) {
    if (g_log == INVALID_HANDLE_VALUE) return;
    DWORD w = 0; WriteFile(g_log, s, (DWORD)strlen(s), &w, NULL);
}
static void alog(const char* fmt, ...) {
    char b[900]; va_list ap; va_start(ap, fmt); vsnprintf(b, sizeof(b), fmt, ap); va_end(ap);
    char line[1024]; int n = snprintf(line, sizeof(line), "[%lu] %s\r\n", (unsigned long)GetCurrentThreadId(), b);
    if (g_log != INVALID_HANDLE_VALUE) { DWORD w = 0; WriteFile(g_log, line, (DWORD)n, &w, NULL); }
}

static void p_fmt_addr(void* addr, char* out, int n) {
    HMODULE h = NULL; WCHAR path[MAX_PATH];
    if (GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCWSTR)addr, &h) && h) {
        DWORD r = GetModuleFileNameW(h, path, MAX_PATH);
        char base[MAX_PATH*2]; WideCharToMultiByte(CP_UTF8, 0, path, r, base, sizeof(base)-1, NULL, NULL); base[r>0?r:0]=0;
        char* sl = strrchr(base, '\\'); if (sl) memmove(base, sl+1, strlen(sl+1)+1);
        snprintf(out, n, "%s+0x%llx", base, (unsigned long long)((BYTE*)addr - (BYTE*)h));
    } else snprintf(out, n, "%p", addr);
}
typedef struct { USHORT Length; USHORT MaximumLength; PWSTR Buffer; } P_USTR;
typedef NTSTATUS (NTAPI *P_NtRaiseHardError_t)(NTSTATUS, ULONG, ULONG, PULONG_PTR, ULONG, PULONG);
static P_NtRaiseHardError_t o_NtRaiseHardError = NULL;
static NTSTATUS NTAPI h_NtRaiseHardError(NTSTATUS st, ULONG np, ULONG mask, PULONG_PTR params, ULONG opt, PULONG resp) {
    char c[300]; p_fmt_addr(__builtin_return_address(0), c, sizeof c);
    char p0[400] = "", p1[400] = "";
    if (params) {
        if ((mask & 1) && params[0]) { P_USTR* u = (P_USTR*)params[0]; if (u->Buffer && u->Length < 500) { int n = WideCharToMultiByte(CP_UTF8, 0, u->Buffer, u->Length/2, p0, sizeof(p0)-1, NULL, NULL); p0[n>0?n:0]=0; } }
        if ((mask & 2) && np > 1 && params[1]) { P_USTR* u = (P_USTR*)params[1]; if (u->Buffer && u->Length < 500) { int n = WideCharToMultiByte(CP_UTF8, 0, u->Buffer, u->Length/2, p1, sizeof(p1)-1, NULL, NULL); p1[n>0?n:0]=0; } }
    }
    alog("CALL NtRaiseHardError caller=%s status=%08lx np=%lu mask=%lx opt=%lu p0='%s' p1='%s'", c, (unsigned long)st, (unsigned long)np, (unsigned long)mask, (unsigned long)opt, p0, p1);
    NTSTATUS r = o_NtRaiseHardError ? o_NtRaiseHardError(st, np, mask, params, opt, resp) : (NTSTATUS)0xC0000022L;
    alog("  NtRaiseHardError ret=%08lx", (unsigned long)r);
    return r;
}

static void ensure_real(void) {
    if (g_real) return;
    if (!g_cs_init) { InitializeCriticalSection(&g_cs); g_cs_init = 1; }
    EnterCriticalSection(&g_cs);
    if (!g_real) g_real = LoadLibraryW(L"C:\\Windows\\System32\\version.dll");
    LeaveCriticalSection(&g_cs);
}
#define REAL(name) ((void*)GetProcAddress(g_real, name))

static void track_add(SC_HANDLE h, LPCWSTR name, DWORD type) {
    if (!h) return;
    EnterCriticalSection(&g_cs);
    for (int i = 0; i < 32; i++) if (!g_svc[i].h) { g_svc[i].h = h; wcsncpy(g_svc[i].name, name ? name : L"", 127); g_svc[i].name[127] = 0; g_svc[i].type = type; break; }
    LeaveCriticalSection(&g_cs);
}
static SvcTrack* track_find(SC_HANDLE h) {
    SvcTrack* r = NULL;
    if (!g_cs_init) return NULL;
    EnterCriticalSection(&g_cs);
    for (int i = 0; i < 32; i++) if (g_svc[i].h == h) { r = &g_svc[i]; break; }
    LeaveCriticalSection(&g_cs);
    return r;
}
static void track_del(SC_HANDLE h) {
    if (!g_cs_init) return;
    EnterCriticalSection(&g_cs);
    for (int i = 0; i < 32; i++) if (g_svc[i].h == h) { g_svc[i].h = NULL; g_svc[i].name[0] = 0; }
    LeaveCriticalSection(&g_cs);
}
static int is_ace(const wchar_t* n) { return n && (wcsstr(n, L"ACE") || wcsstr(n, L"AntiCheat")); }

typedef SC_HANDLE (WINAPI *P_OpenSCManagerW)(LPCWSTR, LPCWSTR, DWORD);
typedef SC_HANDLE (WINAPI *P_OpenSCManagerA)(LPCSTR, LPCSTR, DWORD);
typedef SC_HANDLE (WINAPI *P_OpenServiceW)(SC_HANDLE, LPCWSTR, DWORD);
typedef SC_HANDLE (WINAPI *P_OpenServiceA)(SC_HANDLE, LPCSTR, DWORD);
typedef SC_HANDLE (WINAPI *P_CreateServiceW)(SC_HANDLE, LPCWSTR, LPCWSTR, DWORD, DWORD, DWORD, DWORD, LPCWSTR, LPCWSTR, LPDWORD, LPCWSTR, LPCWSTR, LPCWSTR);
typedef BOOL (WINAPI *P_StartServiceW)(SC_HANDLE, DWORD, LPCWSTR*);
typedef BOOL (WINAPI *P_QueryServiceStatus)(SC_HANDLE, LPSERVICE_STATUS);
typedef BOOL (WINAPI *P_QueryServiceStatusEx)(SC_HANDLE, SC_STATUS_TYPE, LPBYTE, DWORD, LPDWORD);
typedef BOOL (WINAPI *P_ControlService)(SC_HANDLE, DWORD, LPSERVICE_STATUS);
typedef BOOL (WINAPI *P_DeleteService)(SC_HANDLE);
typedef BOOL (WINAPI *P_CloseServiceHandle)(SC_HANDLE);
typedef BOOL (WINAPI *P_ChangeServiceConfigW)(SC_HANDLE, DWORD, DWORD, DWORD, LPCWSTR, LPCWSTR, LPDWORD, LPCWSTR, LPCWSTR, LPCWSTR, LPCWSTR);
typedef BOOL (WINAPI *P_ChangeServiceConfig2W)(SC_HANDLE, DWORD, LPVOID);
typedef BOOL (WINAPI *P_DeviceIoControl)(HANDLE, DWORD, LPVOID, DWORD, LPVOID, DWORD, LPDWORD, LPOVERLAPPED);
typedef HANDLE (WINAPI *P_CreateFileW)(LPCWSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
typedef HANDLE (WINAPI *P_CreateFileA)(LPCSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);

static SC_HANDLE WINAPI h_OpenSCManagerW(LPCWSTR m, LPCWSTR db, DWORD a) {
    P_OpenSCManagerW r = (P_OpenSCManagerW)(g_adv ? GetProcAddress(g_adv, "OpenSCManagerW") : NULL);
    SC_HANDLE h = r ? r(m, db, a) : NULL;
    alog("OpenSCManagerW machine=%ls db=%ls acc=%lx -> %p err=%lu", m ? m : L"(null)", db ? db : L"(null)", (unsigned long)a, h, (unsigned long)GetLastError());
    return h;
}
static SC_HANDLE WINAPI h_OpenSCManagerA(LPCSTR m, LPCSTR db, DWORD a) {
    P_OpenSCManagerA r = (P_OpenSCManagerA)(g_adv ? GetProcAddress(g_adv, "OpenSCManagerA") : NULL);
    SC_HANDLE h = r ? r(m, db, a) : NULL;
    alog("OpenSCManagerA machine=%s db=%s acc=%lx -> %p err=%lu", m ? m : "(null)", db ? db : "(null)", (unsigned long)a, h, (unsigned long)GetLastError());
    return h;
}
static SC_HANDLE WINAPI h_OpenServiceW(SC_HANDLE sc, LPCWSTR name, DWORD a) {
    P_OpenServiceW r = (P_OpenServiceW)(g_adv ? GetProcAddress(g_adv, "OpenServiceW") : NULL);
    SC_HANDLE h = r ? r(sc, name, a) : NULL;
    DWORD e = GetLastError();
    if (h) track_add(h, name, 0);
    alog("OpenServiceW name=%ls acc=%lx -> %p err=%lu", name ? name : L"(null)", (unsigned long)a, h, (unsigned long)e);
    return h;
}
static SC_HANDLE WINAPI h_OpenServiceA(SC_HANDLE sc, LPCSTR name, DWORD a) {
    P_OpenServiceA r = (P_OpenServiceA)(g_adv ? GetProcAddress(g_adv, "OpenServiceA") : NULL);
    SC_HANDLE h = r ? r(sc, name, a) : NULL;
    DWORD e = GetLastError();
    if (h) { wchar_t wn[128]; MultiByteToWideChar(CP_ACP, 0, name ? name : "", -1, wn, 128); track_add(h, wn, 0); }
    alog("OpenServiceA name=%s acc=%lx -> %p err=%lu", name ? name : "(null)", (unsigned long)a, h, (unsigned long)e);
    return h;
}
static SC_HANDLE WINAPI h_CreateServiceW(SC_HANDLE sc, LPCWSTR name, LPCWSTR dn, DWORD acc, DWORD type, DWORD start, DWORD err, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep, LPCWSTR acct, LPCWSTR pwd) {
    P_CreateServiceW r = (P_CreateServiceW)(g_adv ? GetProcAddress(g_adv, "CreateServiceW") : NULL);
    SC_HANDLE h = r ? r(sc, name, dn, acc, type, start, err, bin, grp, tag, dep, acct, pwd) : NULL;
    DWORD e = GetLastError();
    if (h) track_add(h, name, type);
    alog("CreateServiceW name=%ls type=%lx start=%lx bin=%ls -> %p err=%lu", name ? name : L"(null)", (unsigned long)type, (unsigned long)start, bin ? bin : L"(null)", h, (unsigned long)e);
    return h;
}
static BOOL WINAPI h_StartServiceW(SC_HANDLE h, DWORD argc, LPCWSTR* argv) {
    SvcTrack* t = track_find(h);
    if (t && is_ace(t->name)) {
        alog("StartServiceW name=%ls -> FAKE SUCCESS", t->name);
        SetLastError(0);
        return TRUE;
    }
    P_StartServiceW r = (P_StartServiceW)(g_adv ? GetProcAddress(g_adv, "StartServiceW") : NULL);
    BOOL b = r ? r(h, argc, argv) : FALSE;
    alog("StartServiceW name=%ls -> %d err=%lu", t ? t->name : L"(unknown)", b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_QueryServiceStatus(SC_HANDLE h, LPSERVICE_STATUS st) {
    SvcTrack* t = track_find(h);
    if (t && is_ace(t->name)) {
        if (st) { ZeroMemory(st, sizeof(*st)); st->dwServiceType = t->type ? t->type : SERVICE_KERNEL_DRIVER; st->dwCurrentState = SERVICE_RUNNING; st->dwControlsAccepted = SERVICE_ACCEPT_STOP; }
        alog("QueryServiceStatus name=%ls -> FAKE RUNNING", t->name);
        SetLastError(0); return TRUE;
    }
    P_QueryServiceStatus r = (P_QueryServiceStatus)(g_adv ? GetProcAddress(g_adv, "QueryServiceStatus") : NULL);
    BOOL b = r ? r(h, st) : FALSE;
    alog("QueryServiceStatus name=%ls -> %d state=%lu err=%lu", t ? t->name : L"(unknown)", b, st ? (unsigned long)st->dwCurrentState : 0, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_QueryServiceStatusEx(SC_HANDLE h, SC_STATUS_TYPE lvl, LPBYTE buf, DWORD cb, LPDWORD need) {
    SvcTrack* t = track_find(h);
    if (t && is_ace(t->name)) {
        if (buf && cb >= sizeof(SERVICE_STATUS_PROCESS)) {
            ZeroMemory(buf, cb);
            SERVICE_STATUS_PROCESS* p = (SERVICE_STATUS_PROCESS*)buf;
            p->dwServiceType = t->type ? t->type : SERVICE_KERNEL_DRIVER; p->dwCurrentState = SERVICE_RUNNING; p->dwControlsAccepted = SERVICE_ACCEPT_STOP;
        }
        if (need) *need = sizeof(SERVICE_STATUS_PROCESS);
        alog("QueryServiceStatusEx name=%ls -> FAKE RUNNING", t->name);
        SetLastError(0); return TRUE;
    }
    P_QueryServiceStatusEx r = (P_QueryServiceStatusEx)(g_adv ? GetProcAddress(g_adv, "QueryServiceStatusEx") : NULL);
    BOOL b = r ? r(h, lvl, buf, cb, need) : FALSE;
    alog("QueryServiceStatusEx name=%ls -> %d err=%lu", t ? t->name : L"(unknown)", b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_ControlService(SC_HANDLE h, DWORD code, LPSERVICE_STATUS st) {
    SvcTrack* t = track_find(h);
    if (t && is_ace(t->name)) {
        if (st) { ZeroMemory(st, sizeof(*st)); st->dwServiceType = t->type ? t->type : SERVICE_KERNEL_DRIVER; st->dwCurrentState = SERVICE_STOPPED; }
        alog("ControlService name=%ls code=%lx -> FAKE OK", t->name, (unsigned long)code);
        SetLastError(0); return TRUE;
    }
    P_ControlService r = (P_ControlService)(g_adv ? GetProcAddress(g_adv, "ControlService") : NULL);
    BOOL b = r ? r(h, code, st) : FALSE;
    alog("ControlService name=%ls code=%lx -> %d err=%lu", t ? t->name : L"(unknown)", (unsigned long)code, b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_DeleteService(SC_HANDLE h) {
    SvcTrack* t = track_find(h);
    P_DeleteService r = (P_DeleteService)(g_adv ? GetProcAddress(g_adv, "DeleteService") : NULL);
    BOOL b = r ? r(h) : FALSE;
    alog("DeleteService name=%ls -> %d err=%lu", t ? t->name : L"(unknown)", b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_CloseServiceHandle(SC_HANDLE h) {
    P_CloseServiceHandle r = (P_CloseServiceHandle)(g_adv ? GetProcAddress(g_adv, "CloseServiceHandle") : NULL);
    track_del(h);
    return r ? r(h) : FALSE;
}
static BOOL WINAPI h_ChangeServiceConfigW(SC_HANDLE h, DWORD t, DWORD st, DWORD err, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep, LPCWSTR a1, LPCWSTR a2, LPCWSTR pw) {
    SvcTrack* tr = track_find(h);
    P_ChangeServiceConfigW r = (P_ChangeServiceConfigW)(g_adv ? GetProcAddress(g_adv, "ChangeServiceConfigW") : NULL);
    BOOL b = r ? r(h, t, st, err, bin, grp, tag, dep, a1, a2, pw) : FALSE;
    alog("ChangeServiceConfigW name=%ls type=%lx start=%lx bin=%ls -> %d err=%lu", tr ? tr->name : L"(unknown)", (unsigned long)t, (unsigned long)st, bin ? bin : L"(null)", b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_ChangeServiceConfig2W(SC_HANDLE h, DWORD lvl, LPVOID info) {
    SvcTrack* tr = track_find(h);
    P_ChangeServiceConfig2W r = (P_ChangeServiceConfig2W)(g_adv ? GetProcAddress(g_adv, "ChangeServiceConfig2W") : NULL);
    BOOL b = r ? r(h, lvl, info) : FALSE;
    alog("ChangeServiceConfig2W name=%ls level=%lx -> %d err=%lu", tr ? tr->name : L"(unknown)", (unsigned long)lvl, b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_DeviceIoControl(HANDLE h, DWORD code, LPVOID inb, DWORD incb, LPVOID outb, DWORD outcb, LPDWORD ret, LPOVERLAPPED ov) {
    typedef BOOL (WINAPI *P)(HANDLE, DWORD, LPVOID, DWORD, LPVOID, DWORD, LPDWORD, LPOVERLAPPED);
    P r = (P)(g_k32 ? GetProcAddress(g_k32, "DeviceIoControl") : NULL);
    BOOL b = r ? r(h, code, inb, incb, outb, outcb, ret, ov) : FALSE;
    alog("DeviceIoControl h=%p code=%08lx in=%lu out=%lu -> %d err=%lu", h, (unsigned long)code, (unsigned long)incb, (unsigned long)outcb, b, (unsigned long)GetLastError());
    return b;
}
static HANDLE WINAPI h_CreateFileW(LPCWSTR name, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl) {
    if (name && _wcsicmp(name, L"\\\\.\\ACE-BASE") == 0) {
        SetLastError(0);
        alog("CreateFileW name=%ls acc=%lx disp=%lx -> FAKE DEVICE HANDLE 7ACE0001", name, (unsigned long)acc, (unsigned long)disp);
        return (HANDLE)(ULONG_PTR)0x7ACE0001;
    }
    P_CreateFileW r = (P_CreateFileW)(g_k32 ? GetProcAddress(g_k32, "CreateFileW") : NULL);
    HANDLE h = r ? r(name, acc, share, sa, disp, flags, tmpl) : INVALID_HANDLE_VALUE;
    if (name && (wcsstr(name, L"ACE") || wcsstr(name, L"pipe") || wcsstr(name, L"Device") || wcsstr(name, L"driver") || wcsstr(name, L"drivers")))
        alog("CreateFileW name=%ls acc=%lx disp=%lx -> %p err=%lu", name, (unsigned long)acc, (unsigned long)disp, h, (unsigned long)GetLastError());
    return h;
}
static HANDLE WINAPI h_CreateFileA(LPCSTR name, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl) {
    P_CreateFileA r = (P_CreateFileA)(g_k32 ? GetProcAddress(g_k32, "CreateFileA") : NULL);
    HANDLE h = r ? r(name, acc, share, sa, disp, flags, tmpl) : INVALID_HANDLE_VALUE;
    if (name && (strstr(name, "ACE") || strstr(name, "pipe") || strstr(name, "Device") || strstr(name, "driver") || strstr(name, "drivers")))
        alog("CreateFileA name=%s acc=%lx disp=%lx -> %p err=%lu", name, (unsigned long)acc, (unsigned long)disp, h, (unsigned long)GetLastError());
    return h;
}


static HANDLE WINAPI h_CreateNamedPipeW(LPCWSTR name, DWORD om, DWORD pm, DWORD mi, DWORD ob, DWORD ib, DWORD to, LPSECURITY_ATTRIBUTES sa) {
    typedef HANDLE (WINAPI *P)(LPCWSTR,DWORD,DWORD,DWORD,DWORD,DWORD,DWORD,LPSECURITY_ATTRIBUTES);
    P r=(P)(g_k32?GetProcAddress(g_k32,"CreateNamedPipeW"):NULL);
    HANDLE h=r?r(name,om,pm,mi,ob,ib,to,sa):INVALID_HANDLE_VALUE;
    if (h != INVALID_HANDLE_VALUE && name && wcsstr(name, L"99b97c09")) g_pipe99 = h;
    alog("CreateNamedPipeW name=%ls open=%lx mode=%lx max=%lu -> %p err=%lu", name?name:L"(null)",(unsigned long)om,(unsigned long)pm,(unsigned long)mi,h,(unsigned long)GetLastError());
    return h;
}
static BOOL WINAPI h_ConnectNamedPipe(HANDLE h, LPOVERLAPPED ov) {
    alog("ENTER ConnectNamedPipe tid=%lu h=%p", (unsigned long)GetCurrentThreadId(), h);
    typedef BOOL (WINAPI *P)(HANDLE,LPOVERLAPPED);
    P r=(P)(g_k32?GetProcAddress(g_k32,"ConnectNamedPipe"):NULL);
    BOOL b=r?r(h,ov):FALSE;
    alog("ConnectNamedPipe h=%p -> %d err=%lu", h, b, (unsigned long)GetLastError());
    if (b && h == g_pipe99) {
        typedef BOOL (WINAPI *PW)(HANDLE,LPCVOID,DWORD,LPDWORD,LPOVERLAPPED);
        PW pw=(PW)(g_k32?GetProcAddress(g_k32,"WriteFile"):NULL);
        DWORD z=0, wr=0;
        BOOL wb=pw?pw(h,&z,4,&wr,NULL):FALSE;
        alog("FAKE NOTIFY write 99b9 h=%p n=4 -> %d wr=%lu err=%lu", h, wb, (unsigned long)wr, (unsigned long)GetLastError());
    }
    return b;
}
static BOOL WINAPI h_PeekNamedPipe(HANDLE h, LPVOID buf, DWORD len, LPDWORD avail, LPDWORD left, LPDWORD total) {
    alog("ENTER PeekNamedPipe tid=%lu h=%p len=%lu", (unsigned long)GetCurrentThreadId(), h, (unsigned long)len);
    typedef BOOL (WINAPI *P)(HANDLE,LPVOID,DWORD,LPDWORD,LPDWORD,LPDWORD);
    P r=(P)(g_k32?GetProcAddress(g_k32,"PeekNamedPipe"):NULL);
    BOOL b=r?r(h,buf,len,avail,left,total):FALSE;
    alog("PeekNamedPipe h=%p len=%lu -> %d avail=%lu err=%lu", h, (unsigned long)len, b, (unsigned long)(avail?*avail:0), (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_ReadFile(HANDLE h, LPVOID buf, DWORD len, LPDWORD rd, LPOVERLAPPED ov) {
    if (h != g_log && GetFileType(h) == FILE_TYPE_PIPE) alog("ENTER ReadFile tid=%lu h=%p len=%lu", (unsigned long)GetCurrentThreadId(), h, (unsigned long)len);
    typedef BOOL (WINAPI *P)(HANDLE,LPVOID,DWORD,LPDWORD,LPOVERLAPPED);
    P r=(P)(g_k32?GetProcAddress(g_k32,"ReadFile"):NULL);
    BOOL b=r?r(h,buf,len,rd,ov):FALSE;
    if (h != g_log) alog("ReadFile h=%p len=%lu -> %d rd=%lu err=%lu", h, (unsigned long)len, b, (unsigned long)(rd?*rd:0), (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_WriteFile(HANDLE h, LPCVOID buf, DWORD len, LPDWORD wr, LPOVERLAPPED ov) {
    if (h != g_log && GetFileType(h) == FILE_TYPE_PIPE) alog("ENTER WriteFile tid=%lu h=%p len=%lu", (unsigned long)GetCurrentThreadId(), h, (unsigned long)len);
    typedef BOOL (WINAPI *P)(HANDLE,LPCVOID,DWORD,LPDWORD,LPOVERLAPPED);
    P r=(P)(g_k32?GetProcAddress(g_k32,"WriteFile"):NULL);
    BOOL b=r?r(h,buf,len,wr,ov):FALSE;
    if (h != g_log) alog("WriteFile h=%p len=%lu -> %d wr=%lu err=%lu", h, (unsigned long)len, b, (unsigned long)(wr?*wr:0), (unsigned long)GetLastError());
    return b;
}
static DWORD WINAPI h_WaitForSingleObject(HANDLE h, DWORD ms) {
    alog("ENTER WaitForSingleObject tid=%lu h=%p ms=%lu", (unsigned long)GetCurrentThreadId(), h, (unsigned long)ms);
    typedef DWORD (WINAPI *P)(HANDLE,DWORD);
    P r=(P)(g_k32?GetProcAddress(g_k32,"WaitForSingleObject"):NULL);
    DWORD d=r?r(h,ms):WAIT_FAILED;
    alog("WaitForSingleObject h=%p ms=%lu -> %lu err=%lu", h, (unsigned long)ms, (unsigned long)d, (unsigned long)GetLastError());
    return d;
}
static void WINAPI h_ExitProcess(UINT code) {
    alog("ExitProcess code=%lu", (unsigned long)code);
    typedef void (WINAPI *P)(UINT);
    P r=(P)(g_k32?GetProcAddress(g_k32,"ExitProcess"):NULL);
    if (r) r(code);
}
static HMODULE WINAPI h_LoadLibraryW(LPCWSTR name) {
    typedef HMODULE (WINAPI *P)(LPCWSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"LoadLibraryW"):NULL);
    HMODULE h=r?r(name):NULL;
    alog("LoadLibraryW name=%ls -> %p err=%lu", name?name:L"(null)", h, (unsigned long)GetLastError());
    return h;
}
static HMODULE WINAPI h_LoadLibraryA(LPCSTR name) {
    typedef HMODULE (WINAPI *P)(LPCSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"LoadLibraryA"):NULL);
    HMODULE h=r?r(name):NULL;
    alog("LoadLibraryA name=%s -> %p err=%lu", name?name:"(null)", h, (unsigned long)GetLastError());
    return h;
}

static NTSTATUS NTAPI h_NtReadFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key) {
    typedef NTSTATUS (NTAPI *P)(HANDLE, HANDLE, PVOID, PVOID, PVOID, PVOID, ULONG, PVOID, PULONG);
    P r = (P)(g_nt ? GetProcAddress(g_nt, "NtReadFile") : NULL);
    NTSTATUS st = r ? r(h, ev, apc, apcctx, iosb, buf, len, off, key) : (NTSTATUS)0xC0000002L;
    ULONG_PTR info = iosb ? ((ULONG_PTR*)iosb)[1] : 0;
    if (h != g_log) alog("NtReadFile h=%p len=%lu -> st=%08lx info=%llu", h, (unsigned long)len, (unsigned long)st, (unsigned long long)info);
    if ((NTSTATUS)st >= 0 && info && buf) { char hx[128]; DWORD n = (DWORD)(info < 24 ? info : 24); for (DWORD i = 0; i < n; i++) snprintf(hx + i*3, 4, "%02x ", ((BYTE*)buf)[i]); alog("  NtReadFile IN %s", hx); }
    return st;
}
static NTSTATUS NTAPI h_NtWriteFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key) {
    typedef NTSTATUS (NTAPI *P)(HANDLE, HANDLE, PVOID, PVOID, PVOID, PVOID, ULONG, PVOID, PULONG);
    P r = (P)(g_nt ? GetProcAddress(g_nt, "NtWriteFile") : NULL);
    NTSTATUS st = r ? r(h, ev, apc, apcctx, iosb, buf, len, off, key) : (NTSTATUS)0xC0000002L;
    ULONG_PTR info = iosb ? ((ULONG_PTR*)iosb)[1] : 0;
    if (h != g_log) alog("NtWriteFile h=%p len=%lu -> st=%08lx info=%llu", h, (unsigned long)len, (unsigned long)st, (unsigned long long)info);
    if ((NTSTATUS)st >= 0 && buf) { char hx[128]; DWORD n = (DWORD)(len < 24 ? len : 24); for (DWORD i = 0; i < n; i++) snprintf(hx + i*3, 4, "%02x ", ((BYTE*)buf)[i]); alog("  NtWriteFile OUT %s", hx); }
    return st;
}
static BOOL WINAPI h_SetNamedPipeHandleState(HANDLE h, LPDWORD mode, LPDWORD timeout, LPDWORD coll) {
    typedef BOOL (WINAPI *P)(HANDLE, LPDWORD, LPDWORD, LPDWORD);
    P r = (P)(g_k32 ? GetProcAddress(g_k32, "SetNamedPipeHandleState") : NULL);
    BOOL b = r ? r(h, mode, timeout, coll) : FALSE;
    alog("SetNamedPipeHandleState h=%p mode=%lx -> %d err=%lu", h, (unsigned long)(mode ? *mode : 0), b, (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI h_FlushFileBuffers(HANDLE h) {
    typedef BOOL (WINAPI *P)(HANDLE);
    P r = (P)(g_k32 ? GetProcAddress(g_k32, "FlushFileBuffers") : NULL);
    BOOL b = r ? r(h) : FALSE;
    if (h != g_log) alog("FlushFileBuffers h=%p -> %d err=%lu", h, b, (unsigned long)GetLastError());
    return b;
}

static FARPROC WINAPI h_GetProcAddress(HMODULE hm, LPCSTR name);
static HANDLE WINAPI h_CreateEventW(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCWSTR name) {
    typedef HANDLE (WINAPI *P)(LPSECURITY_ATTRIBUTES,BOOL,BOOL,LPCWSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"CreateEventW"):NULL); HANDLE h=r?r(sa,manual,init,name):NULL;
    alog("CreateEventW name=%ls manual=%d init=%d -> %p err=%lu", name?name:L"(null)", manual, init, h, (unsigned long)GetLastError()); return h;
}
static HANDLE WINAPI h_CreateEventA(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCSTR name) {
    typedef HANDLE (WINAPI *P)(LPSECURITY_ATTRIBUTES,BOOL,BOOL,LPCSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"CreateEventA"):NULL); HANDLE h=r?r(sa,manual,init,name):NULL;
    alog("CreateEventA name=%s manual=%d init=%d -> %p err=%lu", name?name:"(null)", manual, init, h, (unsigned long)GetLastError()); return h;
}
static HANDLE WINAPI h_OpenEventW(DWORD acc, BOOL inherit, LPCWSTR name) {
    typedef HANDLE (WINAPI *P)(DWORD,BOOL,LPCWSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"OpenEventW"):NULL); HANDLE h=r?r(acc,inherit,name):NULL;
    alog("OpenEventW name=%ls acc=%lx -> %p err=%lu", name?name:L"(null)", (unsigned long)acc, h, (unsigned long)GetLastError()); return h;
}
static BOOL WINAPI h_SetEvent(HANDLE h) {
    typedef BOOL (WINAPI *P)(HANDLE); P r=(P)(g_k32?GetProcAddress(g_k32,"SetEvent"):NULL); BOOL b=r?r(h):FALSE;
    alog("SetEvent h=%p -> %d", h, b); return b;
}
static BOOL WINAPI h_ResetEvent(HANDLE h) {
    typedef BOOL (WINAPI *P)(HANDLE); P r=(P)(g_k32?GetProcAddress(g_k32,"ResetEvent"):NULL); BOOL b=r?r(h):FALSE;
    alog("ResetEvent h=%p -> %d", h, b); return b;
}
static HANDLE WINAPI h_CreateMutexW(LPSECURITY_ATTRIBUTES sa, BOOL owner, LPCWSTR name) {
    typedef HANDLE (WINAPI *P)(LPSECURITY_ATTRIBUTES,BOOL,LPCWSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"CreateMutexW"):NULL); HANDLE h=r?r(sa,owner,name):NULL;
    alog("CreateMutexW name=%ls owner=%d -> %p err=%lu", name?name:L"(null)", owner, h, (unsigned long)GetLastError()); return h;
}
static HANDLE WINAPI h_OpenMutexW(DWORD acc, BOOL inherit, LPCWSTR name) {
    typedef HANDLE (WINAPI *P)(DWORD,BOOL,LPCWSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"OpenMutexW"):NULL); HANDLE h=r?r(acc,inherit,name):NULL;
    alog("OpenMutexW name=%ls acc=%lx -> %p err=%lu", name?name:L"(null)", (unsigned long)acc, h, (unsigned long)GetLastError()); return h;
}
static BOOL WINAPI h_ReleaseMutex(HANDLE h) {
    typedef BOOL (WINAPI *P)(HANDLE); P r=(P)(g_k32?GetProcAddress(g_k32,"ReleaseMutex"):NULL); BOOL b=r?r(h):FALSE;
    alog("ReleaseMutex h=%p -> %d", h, b); return b;
}
static HANDLE WINAPI h_CreateSemaphoreA(LPSECURITY_ATTRIBUTES sa, LONG init, LONG max, LPCSTR name) {
    typedef HANDLE (WINAPI *P)(LPSECURITY_ATTRIBUTES,LONG,LONG,LPCSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"CreateSemaphoreA"):NULL); HANDLE h=r?r(sa,init,max,name):NULL;
    alog("CreateSemaphoreA name=%s init=%ld max=%ld -> %p err=%lu", name?name:"(null)", init, max, h, (unsigned long)GetLastError()); return h;
}
static BOOL WINAPI h_ReleaseSemaphore(HANDLE h, LONG cnt, LPLONG prev) {
    typedef BOOL (WINAPI *P)(HANDLE,LONG,LPLONG); P r=(P)(g_k32?GetProcAddress(g_k32,"ReleaseSemaphore"):NULL); BOOL b=r?r(h,cnt,prev):FALSE;
    alog("ReleaseSemaphore h=%p cnt=%ld -> %d", h, cnt, b); return b;
}
static DWORD WINAPI h_WaitForMultipleObjects(DWORD n, const HANDLE* hs, BOOL all, DWORD ms) {
    typedef DWORD (WINAPI *P)(DWORD,const HANDLE*,BOOL,DWORD); P r=(P)(g_k32?GetProcAddress(g_k32,"WaitForMultipleObjects"):NULL);
    DWORD d=r?r(n,hs,all,ms):WAIT_FAILED;
    char hsx[256]; int pos=0; hsx[0]=0; for(DWORD i=0;i<n&&i<12&&pos<230;i++) pos+=snprintf(hsx+pos,sizeof(hsx)-pos,"%s%p",i?",":"",hs[i]);
    alog("WaitForMultipleObjects n=%lu [%s] all=%d ms=%lu -> %lu", (unsigned long)n, hsx, all, (unsigned long)ms, (unsigned long)d); return d;
}
static DWORD WINAPI h_WaitForSingleObjectEx(HANDLE h, DWORD ms, BOOL alert) {
    typedef DWORD (WINAPI *P)(HANDLE,DWORD,BOOL); P r=(P)(g_k32?GetProcAddress(g_k32,"WaitForSingleObjectEx"):NULL);
    DWORD d=r?r(h,ms,alert):WAIT_FAILED;
    alog("WaitForSingleObjectEx h=%p ms=%lu alert=%d -> %lu", h, (unsigned long)ms, alert, (unsigned long)d); return d;
}
static const struct { const char* name; void* fn; } g_tbl[] = {
    {"OpenSCManagerW", (void*)&h_OpenSCManagerW}, {"OpenSCManagerA", (void*)&h_OpenSCManagerA},
    {"OpenServiceW", (void*)&h_OpenServiceW}, {"OpenServiceA", (void*)&h_OpenServiceA},
    {"CreateServiceW", (void*)&h_CreateServiceW}, {"StartServiceW", (void*)&h_StartServiceW},
    {"QueryServiceStatus", (void*)&h_QueryServiceStatus}, {"QueryServiceStatusEx", (void*)&h_QueryServiceStatusEx},
    {"ControlService", (void*)&h_ControlService}, {"DeleteService", (void*)&h_DeleteService},
    {"CloseServiceHandle", (void*)&h_CloseServiceHandle}, {"ChangeServiceConfigW", (void*)&h_ChangeServiceConfigW},
    {"ChangeServiceConfig2W", (void*)&h_ChangeServiceConfig2W}, {"DeviceIoControl", (void*)&h_DeviceIoControl},
    {"CreateFileW", (void*)&h_CreateFileW}, {"CreateFileA", (void*)&h_CreateFileA},
    {"CreateNamedPipeW", (void*)&h_CreateNamedPipeW}, {"ConnectNamedPipe", (void*)&h_ConnectNamedPipe},
    {"PeekNamedPipe", (void*)&h_PeekNamedPipe}, {"ReadFile", (void*)&h_ReadFile}, {"WriteFile", (void*)&h_WriteFile},
    {"WaitForSingleObject", (void*)&h_WaitForSingleObject}, {"ExitProcess", (void*)&h_ExitProcess},
    {"LoadLibraryW", (void*)&h_LoadLibraryW}, {"LoadLibraryA", (void*)&h_LoadLibraryA},
    {"NtReadFile", (void*)&h_NtReadFile}, {"NtWriteFile", (void*)&h_NtWriteFile},
    {"SetNamedPipeHandleState", (void*)&h_SetNamedPipeHandleState}, {"FlushFileBuffers", (void*)&h_FlushFileBuffers},
    {"GetProcAddress", (void*)&h_GetProcAddress}, {"CreateEventW", (void*)&h_CreateEventW}, {"CreateEventA", (void*)&h_CreateEventA},
    {"OpenEventW", (void*)&h_OpenEventW}, {"SetEvent", (void*)&h_SetEvent}, {"ResetEvent", (void*)&h_ResetEvent},
    {"CreateMutexW", (void*)&h_CreateMutexW}, {"OpenMutexW", (void*)&h_OpenMutexW}, {"ReleaseMutex", (void*)&h_ReleaseMutex},
    {"CreateSemaphoreA", (void*)&h_CreateSemaphoreA}, {"ReleaseSemaphore", (void*)&h_ReleaseSemaphore},
    {"WaitForMultipleObjects", (void*)&h_WaitForMultipleObjects}, {"WaitForSingleObjectEx", (void*)&h_WaitForSingleObjectEx},
};
static FARPROC WINAPI h_GetProcAddress(HMODULE hm, LPCSTR name) {
    typedef FARPROC (WINAPI *P)(HMODULE,LPCSTR);
    P r=(P)(g_k32?GetProcAddress(g_k32,"GetProcAddress"):NULL);
    FARPROC res=r?r(hm,name):NULL;
    if (name && ((ULONG_PTR)name>>16)) {
        alog("GetProcAddress h=%p name=%s -> %p", hm, name, res);
        for (int i=0;i<(int)(sizeof(g_tbl)/sizeof(g_tbl[0]));i++) if (strcmp(name,g_tbl[i].name)==0) return (FARPROC)g_tbl[i].fn;
    }
    return res;
}

static int patch_iat(void) {
    BYTE* base = (BYTE*)GetModuleHandleW(NULL);
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
    if (dos->e_magic != IMAGE_DOS_SIGNATURE) return 0;
    IMAGE_NT_HEADERS64* nt = (IMAGE_NT_HEADERS64*)(base + dos->e_lfanew);
    IMAGE_DATA_DIRECTORY dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    if (!dir.VirtualAddress) return 0;
    IMAGE_IMPORT_DESCRIPTOR* imp = (IMAGE_IMPORT_DESCRIPTOR*)(base + dir.VirtualAddress);
    int patched = 0;
    for (; imp->Name; imp++) {
        IMAGE_THUNK_DATA64* oft = (IMAGE_THUNK_DATA64*)(base + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk : imp->FirstThunk));
        IMAGE_THUNK_DATA64* ft = (IMAGE_THUNK_DATA64*)(base + imp->FirstThunk);
        for (; oft->u1.AddressOfData; oft++, ft++) {
            if (IMAGE_SNAP_BY_ORDINAL64(oft->u1.Ordinal)) continue;
            const char* fname = (const char*)((IMAGE_IMPORT_BY_NAME*)(base + (DWORD)oft->u1.AddressOfData))->Name;
            for (int i = 0; i < (int)(sizeof(g_tbl)/sizeof(g_tbl[0])); i++) {
                if (strcmp(fname, g_tbl[i].name) == 0) {
                    DWORD oldp = 0;
                    if (VirtualProtect(&ft->u1.Function, sizeof(void*), PAGE_READWRITE, &oldp)) {
                        ft->u1.Function = (ULONGLONG)g_tbl[i].fn;
                        VirtualProtect(&ft->u1.Function, sizeof(void*), oldp, &oldp);
                        patched++;
                    }
                    break;
                }
            }
        }
    }
    return patched;
}

static DWORD WINAPI worker(LPVOID p) {
    (void)p;
    g_log = CreateFileW(L"C:\\Windows\\Temp\\aceproxy.log", FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    g_adv = LoadLibraryW(L"advapi32.dll");
    g_k32 = GetModuleHandleW(L"kernel32.dll");
    g_nt = GetModuleHandleW(L"ntdll.dll");
    wchar_t exe[MAX_PATH]; GetModuleFileNameW(NULL, exe, MAX_PATH);
    alog("=== acever_proxy init pid=%lu exe=%ls advapi32=%p g_log=%p", (unsigned long)GetCurrentProcessId(), exe, g_adv, g_log);
    int n = patch_iat();
    alog("=== IAT patched=%d", n);
    MH_STATUS ms = MH_Initialize();
    void* phr = (void*)GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtRaiseHardError");
    MH_STATUS hs = phr ? MH_CreateHook(phr, (void*)&h_NtRaiseHardError, (void**)&o_NtRaiseHardError) : MH_ERROR_NOT_INITIALIZED;
    MH_STATUS es = (phr && hs == MH_OK) ? MH_EnableHook(phr) : MH_ERROR_NOT_INITIALIZED;
    alog("=== HR hook: init=%d p=%p create=%d enable=%d", (int)ms, phr, (int)hs, (int)es);
    g_ready = 1;
    return 0;
}

static int wait_for_pipe48(void) {
    DWORD t0 = GetTickCount();
    for (int i = 0; i < 3000; i++) {
        SetLastError(0);
        BOOL ok = WaitNamedPipeW(L"\\\\.\\pipe\\48f60068-ab37-487d-af8c-f97226f0690c", 0);
        DWORD e = GetLastError();
        if (ok || e == ERROR_PIPE_BUSY) return (int)(GetTickCount() - t0);
        Sleep(10);
    }
    return -1;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID r) {
    (void)r;
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(h);
        if (!g_cs_init) { InitializeCriticalSection(&g_cs); g_cs_init = 1; }
        ensure_real();
        int waited = wait_for_pipe48();
        worker(NULL);
        alog("=== pipe48 wait_ms=%d", waited);
    }
    return TRUE;
}

/* ---- version.dll exports (forward to System32\version.dll) ---- */
#define EX __declspec(dllexport) WINAPI
DWORD EX GetFileVersionInfoSizeA(LPCSTR f, LPDWORD h) { ensure_real(); typedef DWORD (WINAPI*T)(LPCSTR,LPDWORD); T p=(T)REAL("GetFileVersionInfoSizeA"); return p?p(f,h):0; }
DWORD EX GetFileVersionInfoSizeW(LPCWSTR f, LPDWORD h) { ensure_real(); typedef DWORD (WINAPI*T)(LPCWSTR,LPDWORD); T p=(T)REAL("GetFileVersionInfoSizeW"); return p?p(f,h):0; }
DWORD EX GetFileVersionInfoSizeExA(DWORD fl, LPCSTR f, LPDWORD h) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPCSTR,LPDWORD); T p=(T)REAL("GetFileVersionInfoSizeExA"); return p?p(fl,f,h):0; }
DWORD EX GetFileVersionInfoSizeExW(DWORD fl, LPCWSTR f, LPDWORD h) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPCWSTR,LPDWORD); T p=(T)REAL("GetFileVersionInfoSizeExW"); return p?p(fl,f,h):0; }
BOOL EX GetFileVersionInfoA(LPCSTR f, DWORD h, DWORD len, LPVOID d) { ensure_real(); typedef BOOL (WINAPI*T)(LPCSTR,DWORD,DWORD,LPVOID); T p=(T)REAL("GetFileVersionInfoA"); return p?p(f,h,len,d):FALSE; }
BOOL EX GetFileVersionInfoW(LPCWSTR f, DWORD h, DWORD len, LPVOID d) { ensure_real(); typedef BOOL (WINAPI*T)(LPCWSTR,DWORD,DWORD,LPVOID); T p=(T)REAL("GetFileVersionInfoW"); return p?p(f,h,len,d):FALSE; }
BOOL EX GetFileVersionInfoExA(DWORD fl, LPCSTR f, DWORD h, DWORD len, LPVOID d) { ensure_real(); typedef BOOL (WINAPI*T)(DWORD,LPCSTR,DWORD,DWORD,LPVOID); T p=(T)REAL("GetFileVersionInfoExA"); return p?p(fl,f,h,len,d):FALSE; }
BOOL EX GetFileVersionInfoExW(DWORD fl, LPCWSTR f, DWORD h, DWORD len, LPVOID d) { ensure_real(); typedef BOOL (WINAPI*T)(DWORD,LPCWSTR,DWORD,DWORD,LPVOID); T p=(T)REAL("GetFileVersionInfoExW"); return p?p(fl,f,h,len,d):FALSE; }
BOOL EX GetFileVersionInfoByHandle(DWORD fl, HANDLE hf, LPVOID buf, DWORD len) { ensure_real(); typedef BOOL (WINAPI*T)(DWORD,HANDLE,LPVOID,DWORD); T p=(T)REAL("GetFileVersionInfoByHandle"); return p?p(fl,hf,buf,len):FALSE; }
DWORD EX VerFindFileA(DWORD fl, LPSTR fn, LPSTR wd, LPSTR ad, LPSTR cd, PUINT cl, LPSTR dd, PUINT dl) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPSTR,LPSTR,LPSTR,LPSTR,PUINT,LPSTR,PUINT); T p=(T)REAL("VerFindFileA"); return p?p(fl,fn,wd,ad,cd,cl,dd,dl):0; }
DWORD EX VerFindFileW(DWORD fl, LPWSTR fn, LPWSTR wd, LPWSTR ad, LPWSTR cd, PUINT cl, LPWSTR dd, PUINT dl) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPWSTR,LPWSTR,LPWSTR,LPWSTR,PUINT,LPWSTR,PUINT); T p=(T)REAL("VerFindFileW"); return p?p(fl,fn,wd,ad,cd,cl,dd,dl):0; }
DWORD EX VerInstallFileA(DWORD fl, LPSTR src, LPSTR dst, LPSTR sd, LPSTR dd, LPSTR cd, LPSTR tmp, PUINT tl) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPSTR,LPSTR,LPSTR,LPSTR,LPSTR,LPSTR,PUINT); T p=(T)REAL("VerInstallFileA"); return p?p(fl,src,dst,sd,dd,cd,tmp,tl):0; }
DWORD EX VerInstallFileW(DWORD fl, LPWSTR src, LPWSTR dst, LPWSTR sd, LPWSTR dd, LPWSTR cd, LPWSTR tmp, PUINT tl) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPWSTR,LPWSTR,LPWSTR,LPWSTR,LPWSTR,LPWSTR,PUINT); T p=(T)REAL("VerInstallFileW"); return p?p(fl,src,dst,sd,dd,cd,tmp,tl):0; }
DWORD EX VerLanguageNameA(DWORD lang, LPSTR buf, DWORD cch) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPSTR,DWORD); T p=(T)REAL("VerLanguageNameA"); return p?p(lang,buf,cch):0; }
DWORD EX VerLanguageNameW(DWORD lang, LPWSTR buf, DWORD cch) { ensure_real(); typedef DWORD (WINAPI*T)(DWORD,LPWSTR,DWORD); T p=(T)REAL("VerLanguageNameW"); return p?p(lang,buf,cch):0; }
BOOL EX VerQueryValueA(LPCVOID block, LPCSTR sub, LPVOID* buf, PUINT len) { ensure_real(); typedef BOOL (WINAPI*T)(LPCVOID,LPCSTR,LPVOID*,PUINT); T p=(T)REAL("VerQueryValueA"); return p?p(block,sub,buf,len):FALSE; }
BOOL EX VerQueryValueW(LPCVOID block, LPCWSTR sub, LPVOID* buf, PUINT len) { ensure_real(); typedef BOOL (WINAPI*T)(LPCVOID,LPCWSTR,LPVOID*,PUINT); T p=(T)REAL("VerQueryValueW"); return p?p(block,sub,buf,len):FALSE; }
