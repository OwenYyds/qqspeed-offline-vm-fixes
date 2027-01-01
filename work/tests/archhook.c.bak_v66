// archhook.c - logging + optional spoofing DLL loaded via libtcmalloc_minimal.dll slot
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include "MinHook.h"
#include <winternl.h>
#include <tlhelp32.h>
#include <stdarg.h>
#include <stdio.h>
#include "lobby_payload.h"
#include <string.h>
#include <wchar.h>
#include "d3dcap_early.h"
#include "renderdiag.h"
#include "dbg/dbglog.h"

#ifndef NTSTATUS
typedef LONG NTSTATUS;
#endif

typedef BOOL (WINAPI *PFN_IsWow64Process2)(HANDLE, USHORT*, USHORT*);
typedef BOOL (WINAPI *PFN_IsWow64Process)(HANDLE, PBOOL);
typedef void (WINAPI *PFN_GetSystemInfo)(LPSYSTEM_INFO);
typedef UINT (WINAPI *PFN_GetSystemFirmwareTable)(DWORD, DWORD, PVOID, DWORD);
typedef UINT (WINAPI *PFN_EnumSystemFirmwareTables)(DWORD, PVOID, DWORD);
typedef BOOL (WINAPI *PFN_GetLogicalProcessorInformation)(PVOID, PDWORD);
typedef BOOL (WINAPI *PFN_GetLogicalProcessorInformationEx)(DWORD, PVOID, PDWORD);
typedef BOOL (WINAPI *PFN_IsProcessorFeaturePresent)(DWORD);
typedef HRESULT (WINAPI *PFN_GetMachineTypeAttributes)(USHORT, int*);
typedef LONG (WINAPI *PFN_RegQueryValueExW)(HKEY, LPCWSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
typedef LONG (WINAPI *PFN_RegQueryValueExA)(HKEY, LPCSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
typedef LONG (WINAPI *PFN_RegQueryValueW)(HKEY, LPCWSTR, LPWSTR, PLONG);
typedef LONG (WINAPI *PFN_RegQueryValueA)(HKEY, LPCSTR, LPSTR, PLONG);
typedef LONG (WINAPI *PFN_RegOpenKeyExW)(HKEY, LPCWSTR, DWORD, REGSAM, PHKEY);
typedef LONG (WINAPI *PFN_RegOpenKeyExA)(HKEY, LPCSTR, DWORD, REGSAM, PHKEY);
typedef LONG (WINAPI *PFN_RegOpenKeyW)(HKEY, LPCWSTR, PHKEY);
typedef LONG (WINAPI *PFN_RegOpenKeyA)(HKEY, LPCSTR, PHKEY);
typedef FARPROC (WINAPI *PFN_GetProcAddress)(HMODULE, LPCSTR);
typedef HMODULE (WINAPI *PFN_LoadLibraryW)(LPCWSTR);
typedef HMODULE (WINAPI *PFN_LoadLibraryA)(LPCSTR);
typedef HMODULE (WINAPI *PFN_LoadLibraryExW)(LPCWSTR, HANDLE, DWORD);
typedef HMODULE (WINAPI *PFN_LoadLibraryExA)(LPCSTR, HANDLE, DWORD);
typedef NTSTATUS (NTAPI *PFN_NtQueryInformationProcess)(HANDLE, ULONG, PVOID, ULONG, PULONG);
typedef NTSTATUS (NTAPI *PFN_NtQuerySystemInformation)(ULONG, PVOID, ULONG, PULONG);
typedef LONG (WINAPI *PFN_RtlGetVersion)(PRTL_OSVERSIONINFOW);
typedef SC_HANDLE (WINAPI *PFN_OpenSCManagerA)(LPCSTR, LPCSTR, DWORD);
typedef SC_HANDLE (WINAPI *PFN_OpenSCManagerW)(LPCWSTR, LPCWSTR, DWORD);
typedef SC_HANDLE (WINAPI *PFN_OpenServiceA)(SC_HANDLE, LPCSTR, DWORD);
typedef SC_HANDLE (WINAPI *PFN_OpenServiceW)(SC_HANDLE, LPCWSTR, DWORD);
typedef SC_HANDLE (WINAPI *PFN_CreateServiceW)(SC_HANDLE, LPCWSTR, LPCWSTR, DWORD, DWORD, DWORD, DWORD, LPCWSTR, LPCWSTR, LPDWORD, LPCWSTR, LPCWSTR, LPCWSTR);
typedef BOOL (WINAPI *PFN_StartServiceW)(SC_HANDLE, DWORD, LPCWSTR*);
typedef BOOL (WINAPI *PFN_QueryServiceStatusEx)(SC_HANDLE, SC_STATUS_TYPE, LPBYTE, DWORD, LPDWORD);
typedef BOOL (WINAPI *PFN_QueryServiceStatus)(SC_HANDLE, LPSERVICE_STATUS);
typedef BOOL (WINAPI *PFN_QueryServiceConfigA)(SC_HANDLE, LPQUERY_SERVICE_CONFIGA, DWORD, LPDWORD);
typedef BOOL (WINAPI *PFN_QueryServiceConfigW)(SC_HANDLE, LPQUERY_SERVICE_CONFIGW, DWORD, LPDWORD);
typedef BOOL (WINAPI *PFN_ChangeServiceConfigA)(SC_HANDLE, DWORD, DWORD, DWORD, LPCSTR, LPCSTR, LPDWORD, LPCSTR, LPCSTR, LPCSTR, LPCSTR, LPCSTR, LPCSTR);
typedef BOOL (WINAPI *PFN_ChangeServiceConfigW)(SC_HANDLE, DWORD, DWORD, DWORD, LPCWSTR, LPCWSTR, LPDWORD, LPCWSTR, LPCWSTR, LPCWSTR, LPCWSTR, LPCWSTR, LPCWSTR);
typedef BOOL (WINAPI *PFN_ControlService)(SC_HANDLE, DWORD, LPSERVICE_STATUS);
typedef BOOL (WINAPI *PFN_DeleteService)(SC_HANDLE);
typedef BOOL (WINAPI *PFN_CloseServiceHandle)(SC_HANDLE);
typedef BOOL (WINAPI *PFN_DeviceIoControl)(HANDLE, DWORD, LPVOID, DWORD, LPVOID, DWORD, LPDWORD, LPOVERLAPPED);
typedef HANDLE (WINAPI *PFN_CreateNamedPipeW)(LPCWSTR, DWORD, DWORD, DWORD, DWORD, DWORD, DWORD, LPSECURITY_ATTRIBUTES);
typedef HANDLE (WINAPI *PFN_CreateFileW)(LPCWSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
typedef HANDLE (WINAPI *PFN_CreateFileA)(LPCSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
typedef BOOL (WINAPI *PFN_ReadFile)(HANDLE, LPVOID, DWORD, LPDWORD, LPOVERLAPPED);
typedef BOOL (WINAPI *PFN_WriteFile)(HANDLE, LPCVOID, DWORD, LPDWORD, LPOVERLAPPED);
typedef BOOL (WINAPI *PFN_PeekNamedPipe)(HANDLE, LPVOID, DWORD, LPDWORD, LPDWORD, LPDWORD);
typedef NTSTATUS (NTAPI *PFN_NtReadFile)(HANDLE, HANDLE, PVOID, PVOID, PVOID, PVOID, ULONG, PVOID, PULONG);
typedef NTSTATUS (NTAPI *PFN_NtWriteFile)(HANDLE, HANDLE, PVOID, PVOID, PVOID, PVOID, ULONG, PVOID, PULONG);
typedef BOOL (WINAPI *PFN_CloseHandle)(HANDLE);
typedef VOID (WINAPI *PFN_ExitProcess)(UINT);
typedef BOOL (WINAPI *PFN_TerminateProcess)(HANDLE, UINT);
typedef NTSTATUS (NTAPI *PFN_NtTerminateProcess)(HANDLE, NTSTATUS);
typedef VOID (NTAPI *PFN_RtlExitUserProcess)(NTSTATUS);
typedef HANDLE (WINAPI *PFN_CreateEventW)(LPSECURITY_ATTRIBUTES, BOOL, BOOL, LPCWSTR);
typedef HANDLE (WINAPI *PFN_CreateEventA)(LPSECURITY_ATTRIBUTES, BOOL, BOOL, LPCSTR);
typedef HANDLE (WINAPI *PFN_OpenEventW)(DWORD, BOOL, LPCWSTR);
typedef HANDLE (WINAPI *PFN_OpenEventA)(DWORD, BOOL, LPCSTR);
typedef BOOL (WINAPI *PFN_SetEvent)(HANDLE);
typedef BOOL (WINAPI *PFN_ResetEvent)(HANDLE);
typedef HANDLE (WINAPI *PFN_CreateMutexW)(LPSECURITY_ATTRIBUTES, BOOL, LPCWSTR);
typedef HANDLE (WINAPI *PFN_OpenMutexW)(DWORD, BOOL, LPCWSTR);
typedef BOOL (WINAPI *PFN_ReleaseMutex)(HANDLE);
typedef DWORD (WINAPI *PFN_WaitForSingleObject)(HANDLE, DWORD);
typedef DWORD (WINAPI *PFN_WaitForMultipleObjects)(DWORD, const HANDLE*, BOOL, DWORD);
typedef BOOL (WINAPI *PFN_CreateProcessW)(LPCWSTR, LPWSTR, LPSECURITY_ATTRIBUTES, LPSECURITY_ATTRIBUTES, BOOL, DWORD, LPVOID, LPCWSTR, LPSTARTUPINFOW, LPPROCESS_INFORMATION);
typedef BOOL (WINAPI *PFN_CreateProcessA)(LPCSTR, LPSTR, LPSECURITY_ATTRIBUTES, LPSECURITY_ATTRIBUTES, BOOL, DWORD, LPVOID, LPCSTR, LPSTARTUPINFOA, LPPROCESS_INFORMATION);
#define FAKE_ACE_DEV ((HANDLE)(ULONG_PTR)0x7ACE0001)
#define FAKE_ACE_DEV2 ((HANDLE)(ULONG_PTR)0x7ACE0002)

static HMODULE g_self;
static BYTE* g_self_base;
static HANDLE g_log = INVALID_HANDLE_VALUE;
static int g_cfg_spoof_wow64_2 = 0;
static int g_cfg_spoof_features = 0;
static int g_cfg_spoof_reg = 0;
static int g_cfg_spoof_machineattrs = 0;
static int g_cfg_spoof_firmware = 0;
static int g_cfg_redirect_port = 27015;
static wchar_t g_log_path[MAX_PATH] = L"C:\\Windows\\Temp\\archhook.log";
static CRITICAL_SECTION g_cs;
static int g_cs_inited = 0;

typedef struct { const char* name; void* hook; FARPROC orig; } HEnt;

static void* hk_IsWow64Process2; static void* hk_IsWow64Process;
static void* hk_GetNativeSystemInfo; static void* hk_GetSystemInfo;
static void* hk_GetSystemFirmwareTable; static void* hk_EnumSystemFirmwareTables;
static void* hk_GetLogicalProcessorInformation; static void* hk_GetLogicalProcessorInformationEx;
static void* hk_IsProcessorFeaturePresent; static void* hk_GetMachineTypeAttributes;
static void* hk_RegQueryValueExW; static void* hk_RegQueryValueExA;
static void* hk_RegQueryValueW; static void* hk_RegQueryValueA;
static void* hk_RegOpenKeyExW; static void* hk_RegOpenKeyExA;
static void* hk_RegOpenKeyW; static void* hk_RegOpenKeyA;
static void* hk_GetProcAddress;
static void* hk_LoadLibraryW; static void* hk_LoadLibraryA;
static void* hk_LoadLibraryExW; static void* hk_LoadLibraryExA;
static void* hk_NtQueryInformationProcess; static void* hk_NtQuerySystemInformation;
static void* hk_RtlGetVersion;

static HEnt g_hooks[] = {
    {"IsWow64Process2", NULL, NULL},
    {"IsWow64Process", NULL, NULL},
    {"GetNativeSystemInfo", NULL, NULL},
    {"GetSystemInfo", NULL, NULL},
    {"GetSystemFirmwareTable", NULL, NULL},
    {"EnumSystemFirmwareTables", NULL, NULL},
    {"GetLogicalProcessorInformation", NULL, NULL},
    {"GetLogicalProcessorInformationEx", NULL, NULL},
    {"IsProcessorFeaturePresent", NULL, NULL},
    {"GetMachineTypeAttributes", NULL, NULL},
    {"RegQueryValueExW", NULL, NULL},
    {"RegQueryValueExA", NULL, NULL},
    {"RegQueryValueW", NULL, NULL},
    {"RegQueryValueA", NULL, NULL},
    {"RegOpenKeyExW", NULL, NULL},
    {"RegOpenKeyExA", NULL, NULL},
    {"RegOpenKeyW", NULL, NULL},
    {"RegOpenKeyA", NULL, NULL},
    {"GetProcAddress", NULL, NULL},
    {"LoadLibraryW", NULL, NULL},
    {"LoadLibraryA", NULL, NULL},
    {"LoadLibraryExW", NULL, NULL},
    {"LoadLibraryExA", NULL, NULL},
    {"NtQueryInformationProcess", NULL, NULL},
    {"NtQuerySystemInformation", NULL, NULL},
    {"RtlGetVersion", NULL, NULL},
    {"OpenSCManagerA", NULL, NULL},
    {"OpenSCManagerW", NULL, NULL},
    {"OpenServiceA", NULL, NULL},
    {"OpenServiceW", NULL, NULL},
    {"CreateServiceW", NULL, NULL},
    {"StartServiceW", NULL, NULL},
    {"QueryServiceStatusEx", NULL, NULL},
    {"QueryServiceStatus", NULL, NULL},
    {"QueryServiceConfigA", NULL, NULL},
    {"QueryServiceConfigW", NULL, NULL},
    {"ChangeServiceConfigA", NULL, NULL},
    {"ChangeServiceConfigW", NULL, NULL},
    {"ControlService", NULL, NULL},
    {"DeleteService", NULL, NULL},
    {"CloseServiceHandle", NULL, NULL},
    {"DeviceIoControl", NULL, NULL},
    {"CreateNamedPipeW", NULL, NULL},
    {"CreateFileW", NULL, NULL},
    {"CreateFileA", NULL, NULL},
    {"ReadFile", NULL, NULL},
    {"WriteFile", NULL, NULL},
    {"PeekNamedPipe", NULL, NULL},
    {"NtReadFile", NULL, NULL},
    {"NtWriteFile", NULL, NULL},
    {"CloseHandle", NULL, NULL},
    {"ExitProcess", NULL, NULL},
    {"TerminateProcess", NULL, NULL},
    {"NtTerminateProcess", NULL, NULL},
    {"RtlExitUserProcess", NULL, NULL},
    {"CreateEventW", NULL, NULL},
    {"CreateEventA", NULL, NULL},
    {"OpenEventW", NULL, NULL},
    {"OpenEventA", NULL, NULL},
    {"SetEvent", NULL, NULL},
    {"ResetEvent", NULL, NULL},
    {"CreateMutexW", NULL, NULL},
    {"OpenMutexW", NULL, NULL},
    {"ReleaseMutex", NULL, NULL},
    {"WaitForSingleObject", NULL, NULL},
    {"WaitForMultipleObjects", NULL, NULL},
    {"CreateProcessW", NULL, NULL},
    {"CreateProcessA", NULL, NULL},
};
#define NHOOKS (sizeof(g_hooks)/sizeof(g_hooks[0]))

static void fmt_addr(void* a, char* out, int n) {
    HMODULE hm = NULL;
    if (GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, (LPCWSTR)a, &hm)) {
        wchar_t path[MAX_PATH];
        DWORD len = GetModuleFileNameW(hm, path, MAX_PATH);
        wchar_t* base = path;
        if (len) { wchar_t* p = wcsrchr(path, L'\\'); if (p) base = p + 1; }
        char name[160];
        WideCharToMultiByte(CP_ACP, 0, base, -1, name, sizeof(name), NULL, NULL);
        snprintf(out, n, "%s+0x%llx", name, (unsigned long long)((char*)a - (char*)hm));
    } else {
        snprintf(out, n, "%p", a);
    }
}

static int g_dbg_init = 0;
static void log_msg(const char* fmt, ...) {
    if (!g_dbg_init) { g_dbg_init = 1; dbglog("log_msg first"); }
    if (g_log == INVALID_HANDLE_VALUE) return;
    char buf[1400];
    int n = snprintf(buf, sizeof(buf), "[%lu] ", GetCurrentThreadId());
    va_list ap; va_start(ap, fmt);
    int m = vsnprintf(buf + n, sizeof(buf) - n, fmt, ap);
    va_end(ap);
    if (m < 0) return;
    n += m; if (n > (int)sizeof(buf) - 3) n = (int)sizeof(buf) - 3;
    buf[n++] = '\r'; buf[n++] = '\n';
    DWORD w = 0;
    WriteFile(g_log, buf, (DWORD)n, &w, NULL);
}

static int cfg_bool(const char* data, const char* key) {
    const char* p = strstr(data, key);
    if (!p) return 0;
    p += strlen(key);
    while (*p == ' ' || *p == '\t') p++;
    if (*p == '=') { p++; while (*p == ' ' || *p == '\t') p++; }
    return (*p == '1' || *p == 'y' || *p == 'Y' || *p == 't' || *p == 'T');
}

static void load_cfg(void) {
    wchar_t cfg_path[MAX_PATH];
    GetEnvironmentVariableW(L"ARCHHOOK_CFG", cfg_path, MAX_PATH);
    if (GetFileAttributesW(cfg_path) == INVALID_FILE_ATTRIBUTES)
        wcscpy(cfg_path, L"C:\\Windows\\Temp\\archhook.cfg");
    HANDLE h = CreateFileW(cfg_path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    char data[4096]; DWORD r = 0;
    if (ReadFile(h, data, sizeof(data) - 1, &r, NULL)) {
        data[r] = 0;
        g_cfg_spoof_wow64_2 = cfg_bool(data, "spoof_wow64_2");
        g_cfg_spoof_features = cfg_bool(data, "spoof_features");
        g_cfg_spoof_reg = cfg_bool(data, "spoof_reg");
        g_cfg_spoof_machineattrs = cfg_bool(data, "spoof_machineattrs");
        g_cfg_spoof_firmware = cfg_bool(data, "spoof_firmware");
        const char* rp = strstr(data, "redirect_port=");
        if (rp) {
            int v = atoi(rp + 14);
            if (v > 0 && v < 65536) g_cfg_redirect_port = v;
        }
        const char* lp = strstr(data, "log_path=");
        if (lp) {
            lp += 9;
            char tmp[MAX_PATH];
            int i = 0;
            while (lp[i] && lp[i] != '\r' && lp[i] != '\n' && i < MAX_PATH - 1) { tmp[i] = lp[i]; i++; }
            tmp[i] = 0;
            if (i > 0) MultiByteToWideChar(CP_ACP, 0, tmp, -1, g_log_path, MAX_PATH);
        }
    }
    CloseHandle(h);
}

static void open_log(void) {
    g_log = CreateFileW(g_log_path, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
}

static HEnt* find_hook(const char* name) {
    for (size_t i = 0; i < NHOOKS; i++) if (strcmp(g_hooks[i].name, name) == 0) return &g_hooks[i];
    return NULL;
}

static void init_hooks(void) {
    hk_IsWow64Process2 = (void*)&hk_IsWow64Process2; // placeholder overwritten below
}

static void fmt_addr(void* a, char* out, int n);
static void log_msg(const char* fmt, ...);
static FARPROC get_orig(const char* name);
// forward declarations of hook functions
static BOOL WINAPI hook_CreateProcessW(LPCWSTR app, LPWSTR cmd, LPSECURITY_ATTRIBUTES pa, LPSECURITY_ATTRIBUTES ta, BOOL inherit, DWORD flags, LPVOID env, LPCWSTR cwd, LPSTARTUPINFOW si, LPPROCESS_INFORMATION pi) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    char ab[520]="(null)", cb[1100]="(null)";
    if (app) { int n=WideCharToMultiByte(CP_UTF8,0,app,-1,ab,sizeof(ab)-1,NULL,NULL); ab[n>0?n:0]=0; }
    if (cmd) { int n=WideCharToMultiByte(CP_UTF8,0,cmd,-1,cb,sizeof(cb)-1,NULL,NULL); cb[n>0?n:0]=0; }
    PFN_CreateProcessW real=(PFN_CreateProcessW)get_orig("CreateProcessW");
    WCHAR fakecmd[] = L"C:\\Windows\\System32\\cmd.exe /c exit 0";
    LPCWSTR useapp = app; LPWSTR usecmd = cmd;
    if (cmd && wcsstr(cmd, L"ACE-Setup64.exe")) {
        log_msg("FAKE SETUP CreateProcessW caller=%s original cmd=%s -> cmd.exe /c exit 0", c, cb);
        useapp = NULL; usecmd = fakecmd;
    }
    BOOL b=real?real(useapp,usecmd,pa,ta,inherit,flags,env,cwd,si,pi):FALSE;
    log_msg("CALL CreateProcessW caller=%s app=%s cmd=%s flags=%lx -> %d pid=%lu tid=%lu err=%lu", c, ab, cb, (unsigned long)flags, b, (unsigned long)(b&&pi?pi->dwProcessId:0), (unsigned long)(b&&pi?pi->dwThreadId:0), (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI hook_CreateProcessA(LPCSTR app, LPSTR cmd, LPSECURITY_ATTRIBUTES pa, LPSECURITY_ATTRIBUTES ta, BOOL inherit, DWORD flags, LPVOID env, LPCSTR cwd, LPSTARTUPINFOA si, LPPROCESS_INFORMATION pi) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_CreateProcessA real=(PFN_CreateProcessA)get_orig("CreateProcessA");
    BOOL b=real?real(app,cmd,pa,ta,inherit,flags,env,cwd,si,pi):FALSE;
    log_msg("CALL CreateProcessA caller=%s app=%s cmd=%s flags=%lx -> %d pid=%lu tid=%lu err=%lu", c, app?app:"(null)", cmd?cmd:"(null)", (unsigned long)flags, b, (unsigned long)(b&&pi?pi->dwProcessId:0), (unsigned long)(b&&pi?pi->dwThreadId:0), (unsigned long)GetLastError());
    return b;
}
static BOOL WINAPI hook_IsWow64Process2(HANDLE h, USHORT* pm, USHORT* nm);
static BOOL WINAPI hook_IsWow64Process(HANDLE h, PBOOL pb);
static void WINAPI hook_GetNativeSystemInfo(LPSYSTEM_INFO si);
static void WINAPI hook_GetSystemInfo(LPSYSTEM_INFO si);
static UINT WINAPI hook_GetSystemFirmwareTable(DWORD sig, DWORD id, PVOID buf, DWORD size);
static UINT WINAPI hook_EnumSystemFirmwareTables(DWORD sig, PVOID buf, DWORD size);
static BOOL WINAPI hook_GetLogicalProcessorInformation(PVOID buf, PDWORD len);
static BOOL WINAPI hook_GetLogicalProcessorInformationEx(DWORD rel, PVOID buf, PDWORD len);
static BOOL WINAPI hook_IsProcessorFeaturePresent(DWORD feat);
static HRESULT WINAPI hook_GetMachineTypeAttributes(USHORT machine, int* attrs);
static LONG WINAPI hook_RegQueryValueExW(HKEY h, LPCWSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb);
static LONG WINAPI hook_RegQueryValueExA(HKEY h, LPCSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb);
static LONG WINAPI hook_RegQueryValueW(HKEY h, LPCWSTR name, LPWSTR data, PLONG cb);
static LONG WINAPI hook_RegQueryValueA(HKEY h, LPCSTR name, LPSTR data, PLONG cb);
static LONG WINAPI hook_RegOpenKeyExW(HKEY h, LPCWSTR sub, DWORD opt, REGSAM sam, PHKEY out);
static LONG WINAPI hook_RegOpenKeyExA(HKEY h, LPCSTR sub, DWORD opt, REGSAM sam, PHKEY out);
static LONG WINAPI hook_RegOpenKeyW(HKEY h, LPCWSTR sub, PHKEY out);
static LONG WINAPI hook_RegOpenKeyA(HKEY h, LPCSTR sub, PHKEY out);
static FARPROC WINAPI hook_GetProcAddress(HMODULE h, LPCSTR name);
static HMODULE WINAPI hook_LoadLibraryW(LPCWSTR name);
static HMODULE WINAPI hook_LoadLibraryA(LPCSTR name);
static HMODULE WINAPI hook_LoadLibraryExW(LPCWSTR name, HANDLE file, DWORD flags);
static HMODULE WINAPI hook_LoadLibraryExA(LPCSTR name, HANDLE file, DWORD flags);
static NTSTATUS NTAPI hook_NtQueryInformationProcess(HANDLE h, ULONG cls, PVOID buf, ULONG len, PULONG ret);
static NTSTATUS NTAPI hook_NtQuerySystemInformation(ULONG cls, PVOID buf, ULONG len, PULONG ret);
static LONG WINAPI hook_RtlGetVersion(PRTL_OSVERSIONINFOW vi);
static SC_HANDLE WINAPI hook_OpenSCManagerA(LPCSTR m, LPCSTR db, DWORD acc);
static SC_HANDLE WINAPI hook_OpenSCManagerW(LPCWSTR m, LPCWSTR db, DWORD acc);
static SC_HANDLE WINAPI hook_OpenServiceA(SC_HANDLE h, LPCSTR n, DWORD acc);
static SC_HANDLE WINAPI hook_OpenServiceW(SC_HANDLE h, LPCWSTR n, DWORD acc);
static SC_HANDLE WINAPI hook_CreateServiceW(SC_HANDLE h, LPCWSTR n, LPCWSTR dn, DWORD acc, DWORD st, DWORD err, DWORD dep, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep2, LPCWSTR acct, LPCWSTR pwd);
static BOOL WINAPI hook_StartServiceW(SC_HANDLE h, DWORD argc, LPCWSTR* argv);
static BOOL WINAPI hook_QueryServiceStatusEx(SC_HANDLE h, SC_STATUS_TYPE info, LPBYTE buf, DWORD cb, LPDWORD need);
static BOOL WINAPI hook_QueryServiceStatus(SC_HANDLE h, LPSERVICE_STATUS st);
static BOOL WINAPI hook_QueryServiceConfigA(SC_HANDLE h, LPQUERY_SERVICE_CONFIGA cfg, DWORD cb, LPDWORD need);
static BOOL WINAPI hook_QueryServiceConfigW(SC_HANDLE h, LPQUERY_SERVICE_CONFIGW cfg, DWORD cb, LPDWORD need);
static BOOL WINAPI hook_ChangeServiceConfigA(SC_HANDLE h, DWORD type, DWORD start, DWORD errc, LPCSTR bin, LPCSTR grp, LPDWORD tag, LPCSTR dep, LPCSTR acct, LPCSTR pwd, LPCSTR disp, LPCSTR dep2, LPCSTR scd);
static BOOL WINAPI hook_ChangeServiceConfigW(SC_HANDLE h, DWORD type, DWORD start, DWORD errc, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep, LPCWSTR acct, LPCWSTR pwd, LPCWSTR disp, LPCWSTR dep2, LPCWSTR scd);
static BOOL WINAPI hook_ControlService(SC_HANDLE h, DWORD ctrl, LPSERVICE_STATUS st);
static BOOL WINAPI hook_DeleteService(SC_HANDLE h);
static BOOL WINAPI hook_CloseServiceHandle(SC_HANDLE h);
static BOOL WINAPI hook_DeviceIoControl(HANDLE h, DWORD code, LPVOID inb, DWORD incb, LPVOID outb, DWORD outcb, LPDWORD ret, LPOVERLAPPED ov);
static HANDLE WINAPI hook_CreateNamedPipeW(LPCWSTR n, DWORD open, DWORD mode, DWORD max, DWORD outb, DWORD intb, DWORD to, LPSECURITY_ATTRIBUTES sa);
static HANDLE WINAPI hook_CreateFileW(LPCWSTR n, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl);
static HANDLE WINAPI hook_CreateFileA(LPCSTR n, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl);
static BOOL WINAPI hook_ReadFile(HANDLE h, LPVOID buf, DWORD len, LPDWORD rd, LPOVERLAPPED ov);
static BOOL WINAPI hook_WriteFile(HANDLE h, LPCVOID buf, DWORD len, LPDWORD wr, LPOVERLAPPED ov);
static BOOL WINAPI hook_PeekNamedPipe(HANDLE h, LPVOID buf, DWORD len, LPDWORD avail, LPDWORD left, LPDWORD total);
static NTSTATUS NTAPI hook_NtReadFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key);
static NTSTATUS NTAPI hook_NtWriteFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key);
static BOOL WINAPI hook_CloseHandle(HANDLE h);
static VOID WINAPI hook_ExitProcess(UINT code);
static BOOL WINAPI hook_TerminateProcess(HANDLE h, UINT code);
static NTSTATUS NTAPI hook_NtTerminateProcess(HANDLE h, NTSTATUS st);
static VOID NTAPI hook_RtlExitUserProcess(NTSTATUS st);
static HANDLE WINAPI hook_CreateEventW(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCWSTR name);
static HANDLE WINAPI hook_CreateEventA(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCSTR name);
static HANDLE WINAPI hook_OpenEventW(DWORD acc, BOOL inherit, LPCWSTR name);
static HANDLE WINAPI hook_OpenEventA(DWORD acc, BOOL inherit, LPCSTR name);
static BOOL WINAPI hook_SetEvent(HANDLE h);
static BOOL WINAPI hook_ResetEvent(HANDLE h);
static HANDLE WINAPI hook_CreateMutexW(LPSECURITY_ATTRIBUTES sa, BOOL owner, LPCWSTR name);
static HANDLE WINAPI hook_OpenMutexW(DWORD acc, BOOL inherit, LPCWSTR name);
static BOOL WINAPI hook_ReleaseMutex(HANDLE h);
static DWORD WINAPI hook_WaitForSingleObject(HANDLE h, DWORD ms);
static DWORD WINAPI hook_WaitForMultipleObjects(DWORD n, const HANDLE* hs, BOOL all, DWORD ms);
static BOOL WINAPI hook_CreateProcessW(LPCWSTR app, LPWSTR cmd, LPSECURITY_ATTRIBUTES pa, LPSECURITY_ATTRIBUTES ta, BOOL inherit, DWORD flags, LPVOID env, LPCWSTR cwd, LPSTARTUPINFOW si, LPPROCESS_INFORMATION pi);
static BOOL WINAPI hook_CreateProcessA(LPCSTR app, LPSTR cmd, LPSECURITY_ATTRIBUTES pa, LPSECURITY_ATTRIBUTES ta, BOOL inherit, DWORD flags, LPVOID env, LPCSTR cwd, LPSTARTUPINFOA si, LPPROCESS_INFORMATION pi);
static FARPROC get_orig(const char* name);

static void bind_hooks(void) {
    struct { const char* name; void* fn; } m[] = {
        {"IsWow64Process2", (void*)&hook_IsWow64Process2},
        {"IsWow64Process", (void*)&hook_IsWow64Process},
        {"GetNativeSystemInfo", (void*)&hook_GetNativeSystemInfo},
        {"GetSystemInfo", (void*)&hook_GetSystemInfo},
        {"GetSystemFirmwareTable", (void*)&hook_GetSystemFirmwareTable},
        {"EnumSystemFirmwareTables", (void*)&hook_EnumSystemFirmwareTables},
        {"GetLogicalProcessorInformation", (void*)&hook_GetLogicalProcessorInformation},
        {"GetLogicalProcessorInformationEx", (void*)&hook_GetLogicalProcessorInformationEx},
        {"IsProcessorFeaturePresent", (void*)&hook_IsProcessorFeaturePresent},
        {"GetMachineTypeAttributes", (void*)&hook_GetMachineTypeAttributes},
        {"RegQueryValueExW", (void*)&hook_RegQueryValueExW},
        {"RegQueryValueExA", (void*)&hook_RegQueryValueExA},
        {"RegQueryValueW", (void*)&hook_RegQueryValueW},
        {"RegQueryValueA", (void*)&hook_RegQueryValueA},
        {"RegOpenKeyExW", (void*)&hook_RegOpenKeyExW},
        {"RegOpenKeyExA", (void*)&hook_RegOpenKeyExA},
        {"RegOpenKeyW", (void*)&hook_RegOpenKeyW},
        {"RegOpenKeyA", (void*)&hook_RegOpenKeyA},
        {"GetProcAddress", (void*)&hook_GetProcAddress},
        {"LoadLibraryW", (void*)&hook_LoadLibraryW},
        {"LoadLibraryA", (void*)&hook_LoadLibraryA},
        {"LoadLibraryExW", (void*)&hook_LoadLibraryExW},
        {"LoadLibraryExA", (void*)&hook_LoadLibraryExA},
        {"NtQueryInformationProcess", (void*)&hook_NtQueryInformationProcess},
        {"NtQuerySystemInformation", (void*)&hook_NtQuerySystemInformation},
        {"RtlGetVersion", (void*)&hook_RtlGetVersion},
        {"OpenSCManagerA", (void*)&hook_OpenSCManagerA},
        {"OpenSCManagerW", (void*)&hook_OpenSCManagerW},
        {"OpenServiceA", (void*)&hook_OpenServiceA},
        {"OpenServiceW", (void*)&hook_OpenServiceW},
        {"CreateServiceW", (void*)&hook_CreateServiceW},
        {"StartServiceW", (void*)&hook_StartServiceW},
        {"QueryServiceStatusEx", (void*)&hook_QueryServiceStatusEx},
        {"QueryServiceStatus", (void*)&hook_QueryServiceStatus},
        {"QueryServiceConfigA", (void*)&hook_QueryServiceConfigA},
        {"QueryServiceConfigW", (void*)&hook_QueryServiceConfigW},
        {"ChangeServiceConfigA", (void*)&hook_ChangeServiceConfigA},
        {"ChangeServiceConfigW", (void*)&hook_ChangeServiceConfigW},
        {"ControlService", (void*)&hook_ControlService},
        {"DeleteService", (void*)&hook_DeleteService},
        {"CloseServiceHandle", (void*)&hook_CloseServiceHandle},
        {"DeviceIoControl", (void*)&hook_DeviceIoControl},
        {"CreateNamedPipeW", (void*)&hook_CreateNamedPipeW},
        {"CreateFileW", (void*)&hook_CreateFileW},
        {"CreateFileA", (void*)&hook_CreateFileA},
        {"ReadFile", (void*)&hook_ReadFile},
        {"WriteFile", (void*)&hook_WriteFile},
        {"PeekNamedPipe", (void*)&hook_PeekNamedPipe},
        {"NtReadFile", (void*)&hook_NtReadFile},
        {"NtWriteFile", (void*)&hook_NtWriteFile},
        {"CloseHandle", (void*)&hook_CloseHandle},
        {"ExitProcess", (void*)&hook_ExitProcess},
        {"TerminateProcess", (void*)&hook_TerminateProcess},
        {"NtTerminateProcess", (void*)&hook_NtTerminateProcess},
        {"RtlExitUserProcess", (void*)&hook_RtlExitUserProcess},
        {"CreateEventW", (void*)&hook_CreateEventW},
        {"CreateEventA", (void*)&hook_CreateEventA},
        {"OpenEventW", (void*)&hook_OpenEventW},
        {"OpenEventA", (void*)&hook_OpenEventA},
        {"SetEvent", (void*)&hook_SetEvent},
        {"ResetEvent", (void*)&hook_ResetEvent},
        {"CreateMutexW", (void*)&hook_CreateMutexW},
        {"OpenMutexW", (void*)&hook_OpenMutexW},
        {"ReleaseMutex", (void*)&hook_ReleaseMutex},
        {"WaitForSingleObject", (void*)&hook_WaitForSingleObject},
        {"WaitForMultipleObjects", (void*)&hook_WaitForMultipleObjects},
        {"CreateProcessW", (void*)&hook_CreateProcessW},
        {"CreateProcessA", (void*)&hook_CreateProcessA},
    };
    for (size_t i = 0; i < sizeof(m)/sizeof(m[0]); i++) {
        HEnt* e = find_hook(m[i].name);
        if (e) e->hook = m[i].fn;
    }
}

static FARPROC get_orig(const char* name) {
    HEnt* e = find_hook(name);
    if (!e) return NULL;
    if (e->orig) return e->orig;
    const wchar_t* dll = L"kernel32.dll";
    if (strstr(name, "Reg") || strstr(name, "Service") || strncmp(name, "OpenSCManager", 13) == 0) dll = L"advapi32.dll";
    else if (strncmp(name, "Nt", 2) == 0 || strncmp(name, "Rtl", 3) == 0) dll = L"ntdll.dll";
    e->orig = GetProcAddress(GetModuleHandleW(dll), name);
    if (!e->orig) e->orig = GetProcAddress(GetModuleHandleW(L"kernelbase.dll"), name);
    return e->orig;
}

// registry handle tracking
typedef struct { HKEY h; wchar_t path[512]; } RegEnt;
static RegEnt g_regs[128];
static volatile LONG g_reg_count = 0;

static void track_reg(HKEY root, LPCWSTR sub, HKEY out, LONG ret) {
    if (ret != ERROR_SUCCESS || !out) return;
    if ((LONG_PTR)out == -1 || (LONG_PTR)out == -2) return;
    LONG idx = InterlockedIncrement(&g_reg_count) - 1;
    if (idx < 0 || idx >= 128) return;
    const wchar_t* rn = L"";
    if (root == HKEY_LOCAL_MACHINE) rn = L"HKLM\\";
    else if (root == HKEY_CURRENT_USER) rn = L"HKCU\\";
    else if (root == HKEY_CLASSES_ROOT) rn = L"HKCR\\";
    _snwprintf(g_regs[idx].path, 510, L"%s%s", rn, sub ? sub : L"");
    g_regs[idx].path[510] = 0;
    g_regs[idx].h = out;
    if (idx > 0) { /* keep visible before handle */ }
}

static int reg_path_of(HKEY h, wchar_t* out, int n) {
    LONG cnt = g_reg_count; if (cnt > 128) cnt = 128;
    for (LONG i = cnt - 1; i >= 0; i--) {
        if (g_regs[i].h == h && g_regs[i].path[0]) { wcsncpy(out, g_regs[i].path, n - 1); out[n - 1] = 0; return 1; }
    }
    out[0] = 0; return 0;
}

// ---------- hook implementations ----------
static HANDLE WINAPI hook_CreateEventW(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCWSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_CreateEventW real=(PFN_CreateEventW)get_orig("CreateEventW");
    HANDLE h=real?real(sa,manual,init,name):NULL;
    log_msg("CALL CreateEventW caller=%s name=%ls manual=%d init=%d -> %p err=%lu", c, name?name:L"(null)", manual, init, h, GetLastError());
    return h;
}
static HANDLE WINAPI hook_CreateEventA(LPSECURITY_ATTRIBUTES sa, BOOL manual, BOOL init, LPCSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_CreateEventA real=(PFN_CreateEventA)get_orig("CreateEventA");
    HANDLE h=real?real(sa,manual,init,name):NULL;
    log_msg("CALL CreateEventA caller=%s name=%s manual=%d init=%d -> %p err=%lu", c, name?name:"(null)", manual, init, h, GetLastError());
    return h;
}
static HANDLE WINAPI hook_OpenEventW(DWORD acc, BOOL inherit, LPCWSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_OpenEventW real=(PFN_OpenEventW)get_orig("OpenEventW");
    HANDLE h=real?real(acc,inherit,name):NULL;
    log_msg("CALL OpenEventW caller=%s name=%ls acc=%lx -> %p err=%lu", c, name?name:L"(null)", acc, h, GetLastError());
    return h;
}
static HANDLE WINAPI hook_OpenEventA(DWORD acc, BOOL inherit, LPCSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_OpenEventA real=(PFN_OpenEventA)get_orig("OpenEventA");
    HANDLE h=real?real(acc,inherit,name):NULL;
    log_msg("CALL OpenEventA caller=%s name=%s acc=%lx -> %p err=%lu", c, name?name:"(null)", acc, h, GetLastError());
    return h;
}
static BOOL WINAPI hook_SetEvent(HANDLE h) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_SetEvent real=(PFN_SetEvent)get_orig("SetEvent");
    BOOL b=real?real(h):FALSE;
    log_msg("CALL SetEvent caller=%s h=%p -> %d", c, h, b);
    return b;
}
static BOOL WINAPI hook_ResetEvent(HANDLE h) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_ResetEvent real=(PFN_ResetEvent)get_orig("ResetEvent");
    BOOL b=real?real(h):FALSE;
    log_msg("CALL ResetEvent caller=%s h=%p -> %d", c, h, b);
    return b;
}
static HANDLE WINAPI hook_CreateMutexW(LPSECURITY_ATTRIBUTES sa, BOOL owner, LPCWSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_CreateMutexW real=(PFN_CreateMutexW)get_orig("CreateMutexW");
    HANDLE h=real?real(sa,owner,name):NULL;
    log_msg("CALL CreateMutexW caller=%s name=%ls owner=%d -> %p err=%lu", c, name?name:L"(null)", owner, h, GetLastError());
    return h;
}
static HANDLE WINAPI hook_OpenMutexW(DWORD acc, BOOL inherit, LPCWSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_OpenMutexW real=(PFN_OpenMutexW)get_orig("OpenMutexW");
    HANDLE h=real?real(acc,inherit,name):NULL;
    log_msg("CALL OpenMutexW caller=%s name=%ls acc=%lx -> %p err=%lu", c, name?name:L"(null)", acc, h, GetLastError());
    return h;
}
static BOOL WINAPI hook_ReleaseMutex(HANDLE h) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_ReleaseMutex real=(PFN_ReleaseMutex)get_orig("ReleaseMutex");
    BOOL b=real?real(h):FALSE;
    log_msg("CALL ReleaseMutex caller=%s h=%p -> %d", c, h, b);
    return b;
}
static DWORD WINAPI hook_WaitForSingleObject(HANDLE h, DWORD ms) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_WaitForSingleObject real=(PFN_WaitForSingleObject)get_orig("WaitForSingleObject");
    DWORD d=real?real(h,ms):WAIT_FAILED;
    log_msg("CALL WaitForSingleObject caller=%s h=%p ms=%lu -> %lu", c, h, (unsigned long)ms, (unsigned long)d);
    return d;
}
static DWORD WINAPI hook_WaitForMultipleObjects(DWORD n, const HANDLE* hs, BOOL all, DWORD ms) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_WaitForMultipleObjects real=(PFN_WaitForMultipleObjects)get_orig("WaitForMultipleObjects");
    DWORD d=real?real(n,hs,all,ms):WAIT_FAILED;
    char hsx[200]; int pos=0; hsx[0]=0; for(DWORD i=0;i<n&&i<10&&pos<160;i++) pos+=snprintf(hsx+pos,sizeof(hsx)-pos,"%s%p",i?",":"",hs[i]);
    log_msg("CALL WaitForMultipleObjects caller=%s n=%lu [%s] all=%d ms=%lu -> %lu", c, (unsigned long)n, hsx, all, (unsigned long)ms, (unsigned long)d);
    return d;
}
static BOOL WINAPI hook_IsWow64Process2(HANDLE h, USHORT* pm, USHORT* nm) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_IsWow64Process2 real = (PFN_IsWow64Process2)get_orig("IsWow64Process2");
    BOOL r = FALSE; USHORT a = 0xffff, b = 0xffff;
    if (real) r = real(h, &a, &b);
    if (pm) *pm = a; if (nm) *nm = b;
    if (g_cfg_spoof_wow64_2) {
        if (pm) *pm = 0; if (nm) *nm = 0x8664;
        log_msg("CALL IsWow64Process2 caller=%s real=%d pm=%04x nm=%04x -> SPOOF TRUE pm=0000 nm=8664", c, r, a, b);
        return TRUE;
    }
    log_msg("CALL IsWow64Process2 caller=%s ret=%d pm=%04x nm=%04x", c, r, a, b);
    return r;
}

static BOOL WINAPI hook_IsWow64Process(HANDLE h, PBOOL pb) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_IsWow64Process real = (PFN_IsWow64Process)get_orig("IsWow64Process");
    BOOL r = real ? real(h, pb) : FALSE;
    log_msg("CALL IsWow64Process caller=%s ret=%d val=%d", c, r, (pb ? *pb : -1));
    return r;
}

static void WINAPI hook_GetNativeSystemInfo(LPSYSTEM_INFO si) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetSystemInfo real = (PFN_GetSystemInfo)get_orig("GetNativeSystemInfo");
    if (real) real(si);
    log_msg("CALL GetNativeSystemInfo caller=%s arch=%u level=%u type=%lu ncpu=%lu", c, si ? si->wProcessorArchitecture : 0, si ? si->wProcessorLevel : 0, si ? (unsigned long)si->dwProcessorType : 0, si ? (unsigned long)si->dwNumberOfProcessors : 0);
}

static void WINAPI hook_GetSystemInfo(LPSYSTEM_INFO si) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetSystemInfo real = (PFN_GetSystemInfo)get_orig("GetSystemInfo");
    if (real) real(si);
    log_msg("CALL GetSystemInfo caller=%s arch=%u level=%u type=%lu ncpu=%lu", c, si ? si->wProcessorArchitecture : 0, si ? si->wProcessorLevel : 0, si ? (unsigned long)si->dwProcessorType : 0, si ? (unsigned long)si->dwNumberOfProcessors : 0);
}

static UINT WINAPI hook_GetSystemFirmwareTable(DWORD sig, DWORD id, PVOID buf, DWORD size) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetSystemFirmwareTable real = (PFN_GetSystemFirmwareTable)get_orig("GetSystemFirmwareTable");
    UINT r = real ? real(sig, id, buf, size) : 0;
    char s[5] = { (char)(sig & 0xff), (char)((sig >> 8) & 0xff), (char)((sig >> 16) & 0xff), (char)((sig >> 24) & 0xff), 0 };
    log_msg("CALL GetSystemFirmwareTable caller=%s sig=%s id=%lu size=%lu ret=%u", c, s, (unsigned long)id, (unsigned long)size, r);
    if (g_cfg_spoof_firmware && r == 0) {
        // fail cleanly
    }
    return r;
}

static UINT WINAPI hook_EnumSystemFirmwareTables(DWORD sig, PVOID buf, DWORD size) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_EnumSystemFirmwareTables real = (PFN_EnumSystemFirmwareTables)get_orig("EnumSystemFirmwareTables");
    UINT r = real ? real(sig, buf, size) : 0;
    char s[5] = { (char)(sig & 0xff), (char)((sig >> 8) & 0xff), (char)((sig >> 16) & 0xff), (char)((sig >> 24) & 0xff), 0 };
    log_msg("CALL EnumSystemFirmwareTables caller=%s sig=%s size=%lu ret=%u", c, s, (unsigned long)size, r);
    return r;
}

static BOOL WINAPI hook_GetLogicalProcessorInformation(PVOID buf, PDWORD len) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetLogicalProcessorInformation real = (PFN_GetLogicalProcessorInformation)get_orig("GetLogicalProcessorInformation");
    BOOL r = real ? real(buf, len) : FALSE;
    log_msg("CALL GetLogicalProcessorInformation caller=%s buf=%p len=%lu ret=%d err=%lu", c, buf, (unsigned long)(len ? *len : 0), r, GetLastError());
    return r;
}

static BOOL WINAPI hook_GetLogicalProcessorInformationEx(DWORD rel, PVOID buf, PDWORD len) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetLogicalProcessorInformationEx real = (PFN_GetLogicalProcessorInformationEx)get_orig("GetLogicalProcessorInformationEx");
    BOOL r = real ? real(rel, buf, len) : FALSE;
    log_msg("CALL GetLogicalProcessorInformationEx caller=%s rel=%lu buf=%p len=%lu ret=%d err=%lu", c, (unsigned long)rel, buf, (unsigned long)(len ? *len : 0), r, GetLastError());
    return r;
}

static int is_arm_feature(DWORD f) {
    switch (f) {
        case 18: case 19: case 24: case 25: case 26: case 27:
        case 29: case 30: case 31: case 34: case 43: case 44: case 45:
        case 46: case 47: case 48: case 49: case 50: case 51: case 52:
        case 53: case 54: case 55: case 56: case 57: case 58: case 59: case 60:
            return 1;
    }
    return 0;
}

static BOOL WINAPI hook_IsProcessorFeaturePresent(DWORD feat) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_IsProcessorFeaturePresent real = (PFN_IsProcessorFeaturePresent)get_orig("IsProcessorFeaturePresent");
    BOOL r = real ? real(feat) : FALSE;
    if (g_cfg_spoof_features && is_arm_feature(feat)) {
        log_msg("CALL IsProcessorFeaturePresent caller=%s feat=%lu real=%d -> SPOOF FALSE", c, (unsigned long)feat, r);
        return FALSE;
    }
    log_msg("CALL IsProcessorFeaturePresent caller=%s feat=%lu ret=%d", c, (unsigned long)feat, r);
    return r;
}

static HRESULT WINAPI hook_GetMachineTypeAttributes(USHORT machine, int* attrs) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_GetMachineTypeAttributes real = (PFN_GetMachineTypeAttributes)get_orig("GetMachineTypeAttributes");
    HRESULT hr = real ? real(machine, attrs) : E_NOTIMPL;
    int a = attrs ? *attrs : -1;
    if (g_cfg_spoof_machineattrs) {
        if (machine == 0x8664) { if (attrs) *attrs = 1; log_msg("CALL GetMachineTypeAttributes caller=%s machine=%04x realhr=%08lx attrs=%d -> SPOOF hr=0 attrs=1", c, machine, (unsigned long)hr, a); return 0; }
        if (machine == 0xaa64) { if (attrs) *attrs = 0; log_msg("CALL GetMachineTypeAttributes caller=%s machine=%04x realhr=%08lx attrs=%d -> SPOOF hr=0 attrs=0", c, machine, (unsigned long)hr, a); return 0; }
    }
    log_msg("CALL GetMachineTypeAttributes caller=%s machine=%04x hr=%08lx attrs=%d", c, machine, (unsigned long)hr, a);
    return hr;
}

// registry spoof helpers
typedef struct { int kind; const wchar_t* w; DWORD dw; } FakeVal; // kind 1=sz, 2=dword

static int fake_reg_value(const wchar_t* path, const wchar_t* valname, FakeVal* fv) {
    if (!g_cfg_spoof_reg || !valname) return 0;
    int is_cpu = (wcsstr(path, L"CentralProcessor") != NULL);
    int is_env = (wcsstr(path, L"Session Manager\\Environment") != NULL);
    if (is_cpu) {
        if (_wcsicmp(valname, L"ProcessorNameString") == 0) { fv->kind = 1; fv->w = L"AMD Ryzen 9 5950X 16-Core Processor"; return 1; }
        if (_wcsicmp(valname, L"Identifier") == 0) { fv->kind = 1; fv->w = L"AMD64 Family 25 Model 33 Stepping 0, AuthenticAMD"; return 1; }
        if (_wcsicmp(valname, L"VendorIdentifier") == 0) { fv->kind = 1; fv->w = L"AuthenticAMD"; return 1; }
        if (_wcsicmp(valname, L"FeatureSet") == 0) { fv->kind = 2; fv->dw = 0x00000001; return 1; }
        if (_wcsicmp(valname, L"~MHz") == 0) { fv->kind = 2; fv->dw = 3400; return 1; }
    }
    if (is_env) {
        if (_wcsicmp(valname, L"PROCESSOR_ARCHITECTURE") == 0) { fv->kind = 1; fv->w = L"AMD64"; return 1; }
        if (_wcsicmp(valname, L"PROCESSOR_IDENTIFIER") == 0) { fv->kind = 1; fv->w = L"AMD64 Family 25 Model 33 Stepping 0, AuthenticAMD"; return 1; }
        if (_wcsicmp(valname, L"PROCESSOR_LEVEL") == 0) { fv->kind = 1; fv->w = L"25"; return 1; }
        if (_wcsicmp(valname, L"PROCESSOR_REVISION") == 0) { fv->kind = 1; fv->w = L"2100"; return 1; }
    }
    return 0;
}

static LONG apply_fake_ex(const FakeVal* fv, LPDWORD type, LPBYTE data, LPDWORD cb, int wide) {
    if (fv->kind == 1) {
        if (wide) {
            DWORD need = (DWORD)((wcslen(fv->w) + 1) * sizeof(wchar_t));
            if (!data || !cb || *cb < need) { if (cb) *cb = need; if (type) *type = REG_SZ; return ERROR_MORE_DATA; }
            memcpy(data, fv->w, need); *cb = need; if (type) *type = REG_SZ; return ERROR_SUCCESS;
        } else {
            char mb[512]; int n = WideCharToMultiByte(CP_ACP, 0, fv->w, -1, mb, sizeof mb, NULL, NULL);
            DWORD need = (DWORD)(n > 0 ? n : 1);
            if (!data || !cb || *cb < need) { if (cb) *cb = need; if (type) *type = REG_SZ; return ERROR_MORE_DATA; }
            memcpy(data, mb, need); *cb = need; if (type) *type = REG_SZ; return ERROR_SUCCESS;
        }
    } else {
        DWORD need = sizeof(DWORD);
        if (!data || !cb || *cb < need) { if (cb) *cb = need; if (type) *type = REG_DWORD; return ERROR_MORE_DATA; }
        memcpy(data, &fv->dw, need); *cb = need; if (type) *type = REG_DWORD; return ERROR_SUCCESS;
    }
}

static LONG WINAPI hook_RegQueryValueExW(HKEY h, LPCWSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegQueryValueExW real = (PFN_RegQueryValueExW)get_orig("RegQueryValueExW");
    wchar_t path[512]; reg_path_of(h, path, 512);
    LONG r = real ? real(h, name, res, type, data, cb) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegQueryValueExW caller=%s key=%ls val=%ls ret=%ld type=%lu cb=%lu", c, path[0] ? path : L"?", name ? name : L"(null)", r, (unsigned long)(type ? *type : 0), (unsigned long)(cb ? *cb : 0));
    FakeVal fv;
    if (fake_reg_value(path, name, &fv)) {
        LONG fr = apply_fake_ex(&fv, type, data, cb, 1);
        log_msg("  -> SPOOF RegQueryValueExW %ls\\%ls ret=%ld", path, name, fr);
        return fr;
    }
    return r;
}

static LONG WINAPI hook_RegQueryValueExA(HKEY h, LPCSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegQueryValueExA real = (PFN_RegQueryValueExA)get_orig("RegQueryValueExA");
    wchar_t path[512]; reg_path_of(h, path, 512);
    LONG r = real ? real(h, name, res, type, data, cb) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegQueryValueExA caller=%s key=%ls val=%s ret=%ld type=%lu cb=%lu", c, path[0] ? path : L"?", name ? name : "(null)", r, (unsigned long)(type ? *type : 0), (unsigned long)(cb ? *cb : 0));
    wchar_t wname[256]; wname[0] = 0;
    if (name) MultiByteToWideChar(CP_ACP, 0, name, -1, wname, 256);
    FakeVal fv;
    if (fake_reg_value(path, wname, &fv)) {
        LONG fr = apply_fake_ex(&fv, type, data, cb, 0);
        log_msg("  -> SPOOF RegQueryValueExA %ls\\%ls ret=%ld", path, wname, fr);
        return fr;
    }
    return r;
}

static LONG WINAPI hook_RegQueryValueW(HKEY h, LPCWSTR name, LPWSTR data, PLONG cb) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegQueryValueW real = (PFN_RegQueryValueW)get_orig("RegQueryValueW");
    wchar_t path[512]; reg_path_of(h, path, 512);
    LONG r = real ? real(h, name, data, cb) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegQueryValueW caller=%s key=%ls val=%ls ret=%ld cb=%ld", c, path[0] ? path : L"?", name ? name : L"(null)", r, (long)(cb ? *cb : 0));
    FakeVal fv;
    if (fake_reg_value(path, name, &fv) && fv.kind == 1) {
        DWORD need = (DWORD)((wcslen(fv.w) + 1) * sizeof(wchar_t));
        if (!data || !cb || (DWORD)*cb < need) { if (cb) *cb = (LONG)need; log_msg("  -> SPOOF RegQueryValueW MORE_DATA need=%lu", (unsigned long)need); return ERROR_MORE_DATA; }
        memcpy(data, fv.w, need); if (cb) *cb = (LONG)need;
        log_msg("  -> SPOOF RegQueryValueW %ls\\%ls", path, name);
        return ERROR_SUCCESS;
    }
    return r;
}

static LONG WINAPI hook_RegQueryValueA(HKEY h, LPCSTR name, LPSTR data, PLONG cb) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegQueryValueA real = (PFN_RegQueryValueA)get_orig("RegQueryValueA");
    wchar_t path[512]; reg_path_of(h, path, 512);
    LONG r = real ? real(h, name, data, cb) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegQueryValueA caller=%s key=%ls val=%s ret=%ld cb=%ld", c, path[0] ? path : L"?", name ? name : "(null)", r, (long)(cb ? *cb : 0));
    wchar_t wname[256]; wname[0] = 0;
    if (name) MultiByteToWideChar(CP_ACP, 0, name, -1, wname, 256);
    FakeVal fv;
    if (fake_reg_value(path, wname, &fv) && fv.kind == 1) {
        char mb[512]; int n = WideCharToMultiByte(CP_ACP, 0, fv.w, -1, mb, sizeof mb, NULL, NULL);
        DWORD need = (DWORD)(n > 0 ? n : 1);
        if (!data || !cb || (DWORD)*cb < need) { if (cb) *cb = (LONG)need; log_msg("  -> SPOOF RegQueryValueA MORE_DATA need=%lu", (unsigned long)need); return ERROR_MORE_DATA; }
        memcpy(data, mb, need); if (cb) *cb = (LONG)need;
        log_msg("  -> SPOOF RegQueryValueA %ls\\%s", path, name ? name : "");
        return ERROR_SUCCESS;
    }
    return r;
}

static LONG WINAPI hook_RegOpenKeyExW(HKEY h, LPCWSTR sub, DWORD opt, REGSAM sam, PHKEY out) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegOpenKeyExW real = (PFN_RegOpenKeyExW)get_orig("RegOpenKeyExW");
    LONG r = real ? real(h, sub, opt, sam, out) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegOpenKeyExW caller=%s sub=%ls ret=%ld", c, sub ? sub : L"(null)", r);
    if (r == ERROR_SUCCESS && out) track_reg(h, sub, *out, r);
    return r;
}

static LONG WINAPI hook_RegOpenKeyExA(HKEY h, LPCSTR sub, DWORD opt, REGSAM sam, PHKEY out) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegOpenKeyExA real = (PFN_RegOpenKeyExA)get_orig("RegOpenKeyExA");
    LONG r = real ? real(h, sub, opt, sam, out) : ERROR_CALL_NOT_IMPLEMENTED;
    wchar_t wsub[512]; wsub[0] = 0;
    if (sub) MultiByteToWideChar(CP_ACP, 0, sub, -1, wsub, 512);
    log_msg("CALL RegOpenKeyExA caller=%s sub=%s ret=%ld", c, sub ? sub : "(null)", r);
    if (r == ERROR_SUCCESS && out) track_reg(h, wsub, *out, r);
    return r;
}

static LONG WINAPI hook_RegOpenKeyW(HKEY h, LPCWSTR sub, PHKEY out) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegOpenKeyW real = (PFN_RegOpenKeyW)get_orig("RegOpenKeyW");
    LONG r = real ? real(h, sub, out) : ERROR_CALL_NOT_IMPLEMENTED;
    log_msg("CALL RegOpenKeyW caller=%s sub=%ls ret=%ld", c, sub ? sub : L"(null)", r);
    if (r == ERROR_SUCCESS && out) track_reg(h, sub, *out, r);
    return r;
}

static LONG WINAPI hook_RegOpenKeyA(HKEY h, LPCSTR sub, PHKEY out) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RegOpenKeyA real = (PFN_RegOpenKeyA)get_orig("RegOpenKeyA");
    LONG r = real ? real(h, sub, out) : ERROR_CALL_NOT_IMPLEMENTED;
    wchar_t wsub[512]; wsub[0] = 0;
    if (sub) MultiByteToWideChar(CP_ACP, 0, sub, -1, wsub, 512);
    log_msg("CALL RegOpenKeyA caller=%s sub=%s ret=%ld", c, sub ? sub : "(null)", r);
    if (r == ERROR_SUCCESS && out) track_reg(h, wsub, *out, r);
    return r;
}


// ---------- service / device hooks ----------
typedef struct { SC_HANDLE h; wchar_t name[128]; int fake; } SvcEnt;
static SvcEnt g_svcs[64];
static volatile LONG g_svc_seq = 0;
static volatile LONG g_fake_seq = 0;
static SvcEnt* find_svc(SC_HANDLE h) {
    LONG n = g_svc_seq; if (n > 64) n = 64;
    for (LONG i = 0; i < n; i++) if (g_svcs[i].h == h) return &g_svcs[i];
    return NULL;
}
static void track_svc(SC_HANDLE h, const wchar_t* name, int fake) {
    LONG i = InterlockedIncrement(&g_svc_seq) - 1;
    if (i < 0 || i >= 64) return;
    g_svcs[i].h = h; g_svcs[i].fake = fake;
    if (name) { wcsncpy(g_svcs[i].name, name, 127); g_svcs[i].name[127] = 0; } else g_svcs[i].name[0] = 0;
}
static int svc_is_ace(const wchar_t* n) {
    return n && (wcsstr(n, L"ACE") || wcsstr(n, L"AntiCheat") || wcsstr(n, L"ace") || wcsstr(n, L"anticheat"));
}
static SC_HANDLE make_fake_svc(const wchar_t* name) {
    SC_HANDLE h = (SC_HANDLE)(ULONG_PTR)(0x7ACE1000 + (InterlockedIncrement(&g_fake_seq) & 0x3ff) * 4);
    track_svc(h, name, 1);
    return h;
}
static void fill_svc_status(SERVICE_STATUS_PROCESS* p, DWORD state) {
    if (!p) return;
    ZeroMemory(p, sizeof(*p));
    p->dwServiceType = SERVICE_WIN32_OWN_PROCESS;
    p->dwCurrentState = state;
    p->dwControlsAccepted = SERVICE_ACCEPT_STOP | SERVICE_ACCEPT_SHUTDOWN;
    p->dwProcessId = 4242;
    p->dwServiceFlags = SERVICE_RUNS_IN_SYSTEM_PROCESS;
}
static SC_HANDLE WINAPI hook_OpenSCManagerA(LPCSTR m, LPCSTR db, DWORD acc) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_OpenSCManagerA real = (PFN_OpenSCManagerA)get_orig("OpenSCManagerA");
    SC_HANDLE h = real ? real(m, db, acc) : NULL;
    log_msg("CALL OpenSCManagerA caller=%s machine=%s db=%s acc=%lx ret=%p err=%lu", c, m ? m : "(null)", db ? db : "(null)", (unsigned long)acc, h, GetLastError());
    return h;
}
static SC_HANDLE WINAPI hook_OpenSCManagerW(LPCWSTR m, LPCWSTR db, DWORD acc) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_OpenSCManagerW real = (PFN_OpenSCManagerW)get_orig("OpenSCManagerW");
    SC_HANDLE h = real ? real(m, db, acc) : NULL;
    log_msg("CALL OpenSCManagerW caller=%s machine=%ls db=%ls acc=%lx ret=%p err=%lu", c, m ? m : L"(null)", db ? db : L"(null)", (unsigned long)acc, h, GetLastError());
    return h;
}
static SC_HANDLE WINAPI hook_OpenServiceA(SC_HANDLE h, LPCSTR n, DWORD acc) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    wchar_t wn[128]; wn[0] = 0; if (n) MultiByteToWideChar(CP_ACP, 0, n, -1, wn, 128);
    if (svc_is_ace(wn)) {
        SC_HANDLE r = make_fake_svc(wn);
        log_msg("CALL OpenServiceA caller=%s name=%s acc=%lx -> FAKE SERVICE HANDLE %p", c, n ? n : "(null)", (unsigned long)acc, r);
        SetLastError(0);
        return r;
    }
    PFN_OpenServiceA real = (PFN_OpenServiceA)get_orig("OpenServiceA");
    SC_HANDLE r = real ? real(h, n, acc) : NULL;
    log_msg("CALL OpenServiceA caller=%s name=%s acc=%lx ret=%p err=%lu", c, n ? n : "(null)", (unsigned long)acc, r, GetLastError());
    if (r) track_svc(r, wn, 0);
    return r;
}
static SC_HANDLE WINAPI hook_OpenServiceW(SC_HANDLE h, LPCWSTR n, DWORD acc) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (svc_is_ace(n)) {
        SC_HANDLE r = make_fake_svc(n);
        log_msg("CALL OpenServiceW caller=%s name=%ls acc=%lx -> FAKE SERVICE HANDLE %p", c, n ? n : L"(null)", (unsigned long)acc, r);
        SetLastError(0);
        return r;
    }
    PFN_OpenServiceW real = (PFN_OpenServiceW)get_orig("OpenServiceW");
    SC_HANDLE r = real ? real(h, n, acc) : NULL;
    log_msg("CALL OpenServiceW caller=%s name=%ls acc=%lx ret=%p err=%lu", c, n ? n : L"(null)", (unsigned long)acc, r, GetLastError());
    if (r) track_svc(r, n, 0);
    return r;
}
static SC_HANDLE WINAPI hook_CreateServiceW(SC_HANDLE h, LPCWSTR n, LPCWSTR dn, DWORD acc, DWORD st, DWORD err, DWORD dep, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep2, LPCWSTR acct, LPCWSTR pwd) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (svc_is_ace(n)) {
        SC_HANDLE r = make_fake_svc(n);
        log_msg("CALL CreateServiceW caller=%s name=%ls bin=%ls type=%lu start=%lu acc=%lx -> FAKE SERVICE HANDLE %p", c, n ? n : L"(null)", bin ? bin : L"(null)", (unsigned long)st, (unsigned long)acc, r);
        if (tag) *tag = 0;
        SetLastError(0);
        return r;
    }
    PFN_CreateServiceW real = (PFN_CreateServiceW)get_orig("CreateServiceW");
    SC_HANDLE r = real ? real(h, n, dn, acc, st, err, dep, bin, grp, tag, dep2, acct, pwd) : NULL;
    log_msg("CALL CreateServiceW caller=%s name=%ls bin=%ls acc=%lx st=%lu ret=%p err=%lu", c, n ? n : L"(null)", bin ? bin : L"(null)", (unsigned long)acc, (unsigned long)st, r, GetLastError());
    if (r) track_svc(r, n, 0);
    return r;
}
static BOOL WINAPI hook_StartServiceW(SC_HANDLE h, DWORD argc, LPCWSTR* argv) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        log_msg("CALL StartServiceW caller=%s service=%ls argc=%lu -> FAKE SUCCESS", c, e->name, (unsigned long)argc);
        SetLastError(0);
        return TRUE;
    }
    PFN_StartServiceW real = (PFN_StartServiceW)get_orig("StartServiceW");
    BOOL r = real ? real(h, argc, argv) : FALSE;
    log_msg("CALL StartServiceW caller=%s service=%ls argc=%lu ret=%d err=%lu", c, e ? e->name : L"(unknown)", (unsigned long)argc, r, GetLastError());
    return r;
}
static BOOL WINAPI hook_QueryServiceStatusEx(SC_HANDLE h, SC_STATUS_TYPE info, LPBYTE buf, DWORD cb, LPDWORD need) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        if (buf && cb >= sizeof(SERVICE_STATUS_PROCESS)) fill_svc_status((SERVICE_STATUS_PROCESS*)buf, SERVICE_RUNNING);
        if (need) *need = sizeof(SERVICE_STATUS_PROCESS);
        log_msg("CALL QueryServiceStatusEx caller=%s service=%ls info=%d -> FAKE RUNNING", c, e->name, (int)info);
        SetLastError(0);
        return TRUE;
    }
    PFN_QueryServiceStatusEx real = (PFN_QueryServiceStatusEx)get_orig("QueryServiceStatusEx");
    BOOL r = real ? real(h, info, buf, cb, need) : FALSE;
    DWORD st = (r && buf && cb >= sizeof(SERVICE_STATUS_PROCESS)) ? ((SERVICE_STATUS_PROCESS*)buf)->dwCurrentState : 0xffffffff;
    log_msg("CALL QueryServiceStatusEx caller=%s info=%d ret=%d state=%lu err=%lu", c, (int)info, r, (unsigned long)st, GetLastError());
    return r;
}
static BOOL WINAPI hook_QueryServiceStatus(SC_HANDLE h, LPSERVICE_STATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        if (st) { ZeroMemory(st, sizeof(*st)); st->dwServiceType = SERVICE_WIN32_OWN_PROCESS; st->dwCurrentState = SERVICE_RUNNING; st->dwControlsAccepted = SERVICE_ACCEPT_STOP; }
        log_msg("CALL QueryServiceStatus caller=%s service=%ls -> FAKE RUNNING", c, e->name);
        SetLastError(0);
        return TRUE;
    }
    PFN_QueryServiceStatus real = (PFN_QueryServiceStatus)get_orig("QueryServiceStatus");
    BOOL r = real ? real(h, st) : FALSE;
    log_msg("CALL QueryServiceStatus caller=%s ret=%d state=%lu err=%lu", c, r, (unsigned long)((r && st) ? st->dwCurrentState : 0xffffffff), GetLastError());
    return r;
}
static BOOL WINAPI hook_QueryServiceConfigA(SC_HANDLE h, LPQUERY_SERVICE_CONFIGA cfg, DWORD cb, LPDWORD need) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        char bin[300]; snprintf(bin, sizeof(bin), "C:\\WINDOWS\\system32\\drivers\\%ls", e->name);
        DWORD sz = sizeof(QUERY_SERVICE_CONFIGA) + (DWORD)strlen(bin) + 1;
        if (need) *need = sz;
        if (cfg && cb >= sizeof(QUERY_SERVICE_CONFIGA)) {
            ZeroMemory(cfg, cb < sz ? cb : sz);
            cfg->dwServiceType = SERVICE_WIN32_OWN_PROCESS; cfg->dwStartType = SERVICE_DEMAND_START; cfg->dwErrorControl = SERVICE_ERROR_NORMAL;
            if (cb >= sizeof(QUERY_SERVICE_CONFIGA) + strlen(bin) + 1) memcpy((BYTE*)cfg + sizeof(QUERY_SERVICE_CONFIGA), bin, strlen(bin) + 1);
        }
        log_msg("CALL QueryServiceConfigA caller=%s service=%ls -> FAKE", c, e->name);
        SetLastError(0);
        return TRUE;
    }
    PFN_QueryServiceConfigA real = (PFN_QueryServiceConfigA)get_orig("QueryServiceConfigA");
    BOOL r = real ? real(h, cfg, cb, need) : FALSE;
    log_msg("CALL QueryServiceConfigA caller=%s ret=%d err=%lu", c, r, GetLastError());
    return r;
}
static BOOL WINAPI hook_QueryServiceConfigW(SC_HANDLE h, LPQUERY_SERVICE_CONFIGW cfg, DWORD cb, LPDWORD need) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        wchar_t bin[300]; _snwprintf(bin, 300, L"C:\\WINDOWS\\system32\\drivers\\%ls", e->name);
        DWORD sz = sizeof(QUERY_SERVICE_CONFIGW) + (DWORD)(wcslen(bin) + 1) * 2;
        if (need) *need = sz;
        if (cfg && cb >= sizeof(QUERY_SERVICE_CONFIGW)) {
            ZeroMemory(cfg, cb < sz ? cb : sz);
            cfg->dwServiceType = SERVICE_WIN32_OWN_PROCESS; cfg->dwStartType = SERVICE_DEMAND_START; cfg->dwErrorControl = SERVICE_ERROR_NORMAL;
            if (cb >= sizeof(QUERY_SERVICE_CONFIGW) + (wcslen(bin) + 1) * 2) memcpy((BYTE*)cfg + sizeof(QUERY_SERVICE_CONFIGW), bin, (wcslen(bin) + 1) * 2);
        }
        log_msg("CALL QueryServiceConfigW caller=%s service=%ls -> FAKE", c, e->name);
        SetLastError(0);
        return TRUE;
    }
    PFN_QueryServiceConfigW real = (PFN_QueryServiceConfigW)get_orig("QueryServiceConfigW");
    BOOL r = real ? real(h, cfg, cb, need) : FALSE;
    log_msg("CALL QueryServiceConfigW caller=%s ret=%d err=%lu", c, r, GetLastError());
    return r;
}
static BOOL WINAPI hook_ChangeServiceConfigW(SC_HANDLE h, DWORD type, DWORD start, DWORD errc, LPCWSTR bin, LPCWSTR grp, LPDWORD tag, LPCWSTR dep, LPCWSTR acct, LPCWSTR pwd, LPCWSTR disp, LPCWSTR dep2, LPCWSTR scd) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        log_msg("CALL ChangeServiceConfigW caller=%s service=%ls bin=%ls -> FAKE SUCCESS", c, e->name, bin ? bin : L"(null)");
        SetLastError(0);
        return TRUE;
    }
    PFN_ChangeServiceConfigW real = (PFN_ChangeServiceConfigW)get_orig("ChangeServiceConfigW");
    BOOL r = real ? real(h, type, start, errc, bin, grp, tag, dep, acct, pwd, disp, dep2, scd) : FALSE;
    log_msg("CALL ChangeServiceConfigW caller=%s bin=%ls ret=%d err=%lu", c, bin ? bin : L"(null)", r, GetLastError());
    return r;
}
static BOOL WINAPI hook_ChangeServiceConfigA(SC_HANDLE h, DWORD type, DWORD start, DWORD errc, LPCSTR bin, LPCSTR grp, LPDWORD tag, LPCSTR dep, LPCSTR acct, LPCSTR pwd, LPCSTR disp, LPCSTR dep2, LPCSTR scd) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        log_msg("CALL ChangeServiceConfigA caller=%s service=%ls bin=%s -> FAKE SUCCESS", c, e->name, bin ? bin : "(null)");
        SetLastError(0);
        return TRUE;
    }
    PFN_ChangeServiceConfigA real = (PFN_ChangeServiceConfigA)get_orig("ChangeServiceConfigA");
    BOOL r = real ? real(h, type, start, errc, bin, grp, tag, dep, acct, pwd, disp, dep2, scd) : FALSE;
    log_msg("CALL ChangeServiceConfigA caller=%s bin=%s ret=%d err=%lu", c, bin ? bin : "(null)", r, GetLastError());
    return r;
}
static BOOL WINAPI hook_ControlService(SC_HANDLE h, DWORD ctrl, LPSERVICE_STATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        if (st) { ZeroMemory(st, sizeof(*st)); st->dwServiceType = SERVICE_WIN32_OWN_PROCESS; st->dwCurrentState = SERVICE_STOPPED; }
        log_msg("CALL ControlService caller=%s service=%ls ctrl=%lu -> FAKE STOPPED", c, e->name, (unsigned long)ctrl);
        SetLastError(0);
        return TRUE;
    }
    PFN_ControlService real = (PFN_ControlService)get_orig("ControlService");
    BOOL r = real ? real(h, ctrl, st) : FALSE;
    log_msg("CALL ControlService caller=%s ctrl=%lu ret=%d err=%lu", c, (unsigned long)ctrl, r, GetLastError());
    return r;
}
static BOOL WINAPI hook_DeleteService(SC_HANDLE h) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    SvcEnt* e = find_svc(h);
    if (e && e->fake) {
        log_msg("CALL DeleteService caller=%s service=%ls -> FAKE SUCCESS", c, e->name);
        SetLastError(0);
        return TRUE;
    }
    PFN_DeleteService real = (PFN_DeleteService)get_orig("DeleteService");
    BOOL r = real ? real(h) : FALSE;
    log_msg("CALL DeleteService caller=%s ret=%d err=%lu", c, r, GetLastError());
    return r;
}
static BOOL WINAPI hook_CloseServiceHandle(SC_HANDLE h) {
    SvcEnt* e = find_svc(h);
    if (e && e->fake) return TRUE;
    PFN_CloseServiceHandle real = (PFN_CloseServiceHandle)get_orig("CloseServiceHandle");
    return real ? real(h) : FALSE;
}
static void log_hex(const char* tag, const void* p, DWORD n) {
    if (!p || !n) return;
    char buf[400]; int pos = 0; const unsigned char* b = (const unsigned char*)p;
    DWORD m = n > 64 ? 64 : n;
    for (DWORD i = 0; i < m && pos < (int)sizeof(buf)-4; i++) pos += snprintf(buf+pos, sizeof(buf)-pos, "%02x", b[i]);
    buf[pos] = 0;
    log_msg("%s n=%lu hex=%s", tag, (unsigned long)n, buf);
}
static BOOL WINAPI hook_DeviceIoControl(HANDLE h, DWORD code, LPVOID inb, DWORD incb, LPVOID outb, DWORD outcb, LPDWORD ret, LPOVERLAPPED ov) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) {
        log_msg("CALL DeviceIoControl caller=%s %s code=%08lx incb=%lu outcb=%lu", c, h == FAKE_ACE_DEV ? "FAKE_DEV" : "FAKE_DEV2", (unsigned long)code, (unsigned long)incb, (unsigned long)outcb);
        log_hex("  IN", inb, incb);
        if (outb && outcb) ZeroMemory(outb, outcb);
        if (ret) *ret = outcb;
        SetLastError(0);
        return TRUE;
    }
    PFN_DeviceIoControl real = (PFN_DeviceIoControl)get_orig("DeviceIoControl");
    BOOL r = real ? real(h, code, inb, incb, outb, outcb, ret, ov) : FALSE;
    log_msg("CALL DeviceIoControl caller=%s h=%p code=%08lx incb=%lu outcb=%lu ret=%d err=%lu", c, h, (unsigned long)code, (unsigned long)incb, (unsigned long)outcb, r, GetLastError());
    return r;
}
static HANDLE WINAPI hook_CreateNamedPipeW(LPCWSTR n, DWORD open, DWORD mode, DWORD max, DWORD outb, DWORD intb, DWORD to, LPSECURITY_ATTRIBUTES sa) {
    PFN_CreateNamedPipeW real = (PFN_CreateNamedPipeW)get_orig("CreateNamedPipeW");
    HANDLE h = real ? real(n, open, mode, max, outb, intb, to, sa) : INVALID_HANDLE_VALUE;
    if (n && wcsstr(n, L"48f60068")) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL CreateNamedPipeW caller=%s name=%ls -> %p err=%lu SLEEP 300ms", c, n, h, GetLastError());
        Sleep(300);
    }
    return h;
}
static HANDLE WINAPI hook_CreateFileW(LPCWSTR n, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl) {
    if (n && (_wcsicmp(n, L"\\\\.\\ACE-BASE") == 0 || _wcsicmp(n, L"\\\\.\\ACE-ADVT") == 0)) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL CreateFileW caller=%s name=%ls -> FAKE DEVICE HANDLE", c, n);
        SetLastError(0);
        return _wcsicmp(n, L"\\\\.\\ACE-ADVT") == 0 ? FAKE_ACE_DEV2 : FAKE_ACE_DEV;
    }
    PFN_CreateFileW real = (PFN_CreateFileW)get_orig("CreateFileW");
    HANDLE h = real ? real(n, acc, share, sa, disp, flags, tmpl) : INVALID_HANDLE_VALUE;
    if (n && (wcsstr(n, L"\\\\.\\") || wcsstr(n, L"ACE") || wcsstr(n, L"ace") || wcsstr(n, L"Driver") || wcsstr(n, L"drivers"))) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL CreateFileW caller=%s name=%ls acc=%lx disp=%lu ret=%p err=%lu", c, n, (unsigned long)acc, (unsigned long)disp, h, GetLastError());
    }
    return h;
}
static HANDLE WINAPI hook_CreateFileA(LPCSTR n, DWORD acc, DWORD share, LPSECURITY_ATTRIBUTES sa, DWORD disp, DWORD flags, HANDLE tmpl) {
    if (n && (_stricmp(n, "\\\\.\\ACE-BASE") == 0 || _stricmp(n, "\\\\.\\ACE-ADVT") == 0)) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL CreateFileA caller=%s name=%s -> FAKE DEVICE HANDLE", c, n);
        SetLastError(0);
        return _stricmp(n, "\\\\.\\ACE-ADVT") == 0 ? FAKE_ACE_DEV2 : FAKE_ACE_DEV;
    }
    PFN_CreateFileA real = (PFN_CreateFileA)get_orig("CreateFileA");
    HANDLE h = real ? real(n, acc, share, sa, disp, flags, tmpl) : INVALID_HANDLE_VALUE;
    if (n && (strstr(n, "\\\\.\\") || strstr(n, "ACE") || strstr(n, "ace") || strstr(n, "Driver") || strstr(n, "drivers"))) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL CreateFileA caller=%s name=%s acc=%lx disp=%lu ret=%p err=%lu", c, n, (unsigned long)acc, (unsigned long)disp, h, GetLastError());
    }
    return h;
}
static BOOL WINAPI hook_ReadFile(HANDLE h, LPVOID buf, DWORD len, LPDWORD rd, LPOVERLAPPED ov) {
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL ReadFile caller=%s %s len=%lu -> FAKE", c, h == FAKE_ACE_DEV ? "FAKE_DEV" : "FAKE_DEV2", (unsigned long)len);
        if (buf && len) ZeroMemory(buf, len);
        if (rd) *rd = len;
        SetLastError(0);
        return TRUE;
    }
    if (GetFileType(h) == FILE_TYPE_PIPE) { char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c); log_msg("PIPE ENTER ReadFile caller=%s h=%p len=%lu", c, h, (unsigned long)len); }
    PFN_ReadFile real = (PFN_ReadFile)get_orig("ReadFile");
    BOOL b = real ? real(h, buf, len, rd, ov) : FALSE;
    if (GetFileType(h) == FILE_TYPE_PIPE) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("PIPE ReadFile caller=%s h=%p len=%lu -> %d rd=%lu err=%lu", c, h, (unsigned long)len, b, (unsigned long)(rd ? *rd : 0), GetLastError());
        if (b && rd && *rd) log_hex("  IN", buf, *rd);
    }
    return b;
}
static BOOL WINAPI hook_WriteFile(HANDLE h, LPCVOID buf, DWORD len, LPDWORD wr, LPOVERLAPPED ov) {
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("CALL WriteFile caller=%s %s len=%lu -> FAKE", c, h == FAKE_ACE_DEV ? "FAKE_DEV" : "FAKE_DEV2", (unsigned long)len);
        log_hex("  OUT", buf, len);
        if (wr) *wr = len;
        SetLastError(0);
        return TRUE;
    }
    if (GetFileType(h) == FILE_TYPE_PIPE) { char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c); log_msg("PIPE ENTER WriteFile caller=%s h=%p len=%lu", c, h, (unsigned long)len); }
    PFN_WriteFile real = (PFN_WriteFile)get_orig("WriteFile");
    BOOL b = real ? real(h, buf, len, wr, ov) : FALSE;
    if (GetFileType(h) == FILE_TYPE_PIPE) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("PIPE WriteFile caller=%s h=%p len=%lu -> %d wr=%lu err=%lu", c, h, (unsigned long)len, b, (unsigned long)(wr ? *wr : 0), GetLastError());
        if (b && wr && *wr) log_hex("  OUT", buf, *wr);
    }
    return b;
}
static BOOL WINAPI hook_PeekNamedPipe(HANDLE h, LPVOID buf, DWORD len, LPDWORD avail, LPDWORD left, LPDWORD total) {
    if (GetFileType(h) == FILE_TYPE_PIPE) { char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c); log_msg("PIPE ENTER PeekNamedPipe caller=%s h=%p len=%lu", c, h, (unsigned long)len); }
    PFN_PeekNamedPipe real = (PFN_PeekNamedPipe)get_orig("PeekNamedPipe");
    BOOL b = real ? real(h, buf, len, avail, left, total) : FALSE;
    if (GetFileType(h) == FILE_TYPE_PIPE) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        log_msg("PIPE PeekNamedPipe caller=%s h=%p len=%lu -> %d avail=%lu err=%lu", c, h, (unsigned long)len, b, (unsigned long)(avail ? *avail : 0), GetLastError());
    }
    return b;
}
static NTSTATUS NTAPI hook_NtReadFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key) {
    if (GetFileType(h) == FILE_TYPE_PIPE) { char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c); log_msg("PIPE ENTER NtReadFile caller=%s h=%p len=%lu", c, h, (unsigned long)len); }
    PFN_NtReadFile real = (PFN_NtReadFile)get_orig("NtReadFile");
    NTSTATUS st = real ? real(h, ev, apc, apcctx, iosb, buf, len, off, key) : (NTSTATUS)0xC0000002L;
    if (GetFileType(h) == FILE_TYPE_PIPE) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        ULONG_PTR info = iosb ? ((ULONG_PTR*)iosb)[1] : 0;
        log_msg("PIPE NtReadFile caller=%s h=%p len=%lu -> st=%08lx info=%llu", c, h, (unsigned long)len, (unsigned long)st, (unsigned long long)info);
        if ((NTSTATUS)st >= 0 && info) log_hex("  IN", buf, (DWORD)info);
    }
    return st;
}
static NTSTATUS NTAPI hook_NtWriteFile(HANDLE h, HANDLE ev, PVOID apc, PVOID apcctx, PVOID iosb, PVOID buf, ULONG len, PVOID off, PULONG key) {
    if (GetFileType(h) == FILE_TYPE_PIPE) { char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c); log_msg("PIPE ENTER NtWriteFile caller=%s h=%p len=%lu", c, h, (unsigned long)len); }
    PFN_NtWriteFile real = (PFN_NtWriteFile)get_orig("NtWriteFile");
    NTSTATUS st = real ? real(h, ev, apc, apcctx, iosb, buf, len, off, key) : (NTSTATUS)0xC0000002L;
    if (GetFileType(h) == FILE_TYPE_PIPE) {
        char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
        ULONG_PTR info = iosb ? ((ULONG_PTR*)iosb)[1] : 0;
        log_msg("PIPE NtWriteFile caller=%s h=%p len=%lu -> st=%08lx info=%llu", c, h, (unsigned long)len, (unsigned long)st, (unsigned long long)info);
        if ((NTSTATUS)st >= 0) log_hex("  OUT", buf, (DWORD)(info ? info : len));
    }
    return st;
}
static BOOL WINAPI hook_CloseHandle(HANDLE h) {
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) return TRUE;
    PFN_CloseHandle real = (PFN_CloseHandle)get_orig("CloseHandle");
    return real ? real(h) : FALSE;
}

static void log_stack(const char* tag) {
    void* st[24];
    USHORT n = RtlCaptureStackBackTrace(0, 24, st, NULL);
    log_msg("%s stack n=%u", tag, (unsigned)n);
    for (USHORT i = 0; i < n; i++) {
        char cc[160]; fmt_addr(st[i], cc, sizeof cc);
        log_msg("  %s", cc);
    }
}
static VOID WINAPI hook_ExitProcess(UINT code) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    log_msg("CALL ExitProcess code=%u caller=%s", code, c);
    log_stack("EXITPROCESS");
    PFN_ExitProcess real = (PFN_ExitProcess)get_orig("ExitProcess");
    if (real) real(code);
}
static BOOL WINAPI hook_TerminateProcess(HANDLE h, UINT code) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    log_msg("CALL TerminateProcess h=%p code=%u caller=%s", h, code, c);
    log_stack("TERMINATEPROCESS");
    PFN_TerminateProcess real = (PFN_TerminateProcess)get_orig("TerminateProcess");
    return real ? real(h, code) : FALSE;
}
static NTSTATUS NTAPI hook_NtTerminateProcess(HANDLE h, NTSTATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    log_msg("CALL NtTerminateProcess h=%p status=0x%08lX caller=%s", h, (unsigned long)st, c);
    log_stack("NTTERMINATEPROCESS");
    PFN_NtTerminateProcess real = (PFN_NtTerminateProcess)get_orig("NtTerminateProcess");
    return real ? real(h, st) : (NTSTATUS)0xC0000002L;
}
static VOID NTAPI hook_RtlExitUserProcess(NTSTATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    log_msg("CALL RtlExitUserProcess status=0x%08lX caller=%s", (unsigned long)st, c);
    log_stack("RTLEXIT");
    PFN_RtlExitUserProcess real = (PFN_RtlExitUserProcess)get_orig("RtlExitUserProcess");
    if (real) real(st);
}

static FARPROC WINAPI hook_GetProcAddress(HMODULE h, LPCSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    FARPROC real = GetProcAddress(h, name);
    if (name && ((ULONG_PTR)name >> 16) != 0) {
        if (strcmp(name, "GetProcAddress") == 0) {
            log_msg("CALL GetProcAddress caller=%s name=GetProcAddress real=%p -> REAL", c, (void*)real);
            return real;
        }
        HEnt* e = find_hook(name);
        if (e && e->hook) {
            if (real) e->orig = real;
            log_msg("CALL GetProcAddress caller=%s name=%s real=%p -> HOOK", c, name, (void*)real);
            return (FARPROC)e->hook;
        }
        if (strstr(name, "Wow64") || strstr(name, "SystemInfo") || strstr(name, "Processor") || strstr(name, "Firmware") || strstr(name, "MachineType") || strstr(name, "RegQuery") || strstr(name, "RegOpen"))
            log_msg("CALL GetProcAddress caller=%s name=%s real=%p", c, name, (void*)real);
    }
    return real;
}

static HMODULE WINAPI hook_LoadLibraryW(LPCWSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_LoadLibraryW real = (PFN_LoadLibraryW)get_orig("LoadLibraryW");
    HMODULE h = real ? real(name) : NULL;
    log_msg("CALL LoadLibraryW caller=%s name=%ls ret=%p", c, name ? name : L"(null)", h);
    return h;
}
static HMODULE WINAPI hook_LoadLibraryA(LPCSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_LoadLibraryA real = (PFN_LoadLibraryA)get_orig("LoadLibraryA");
    HMODULE h = real ? real(name) : NULL;
    log_msg("CALL LoadLibraryA caller=%s name=%s ret=%p", c, name ? name : "(null)", h);
    return h;
}
static HMODULE WINAPI hook_LoadLibraryExW(LPCWSTR name, HANDLE file, DWORD flags) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_LoadLibraryExW real = (PFN_LoadLibraryExW)get_orig("LoadLibraryExW");
    HMODULE h = real ? real(name, file, flags) : NULL;
    log_msg("CALL LoadLibraryExW caller=%s name=%ls flags=%lx ret=%p", c, name ? name : L"(null)", (unsigned long)flags, h);
    return h;
}
static HMODULE WINAPI hook_LoadLibraryExA(LPCSTR name, HANDLE file, DWORD flags) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_LoadLibraryExA real = (PFN_LoadLibraryExA)get_orig("LoadLibraryExA");
    HMODULE h = real ? real(name, file, flags) : NULL;
    log_msg("CALL LoadLibraryExA caller=%s name=%s flags=%lx ret=%p", c, name ? name : "(null)", (unsigned long)flags, h);
    return h;
}

static NTSTATUS NTAPI hook_NtQueryInformationProcess(HANDLE h, ULONG cls, PVOID buf, ULONG len, PULONG ret) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_NtQueryInformationProcess real = (PFN_NtQueryInformationProcess)get_orig("NtQueryInformationProcess");
    NTSTATUS st = real ? real(h, cls, buf, len, ret) : (NTSTATUS)0xC0000001;
    log_msg("CALL NtQueryInformationProcess caller=%s cls=%lu len=%lu st=%08lx", c, (unsigned long)cls, (unsigned long)len, (unsigned long)st);
    return st;
}

static NTSTATUS NTAPI hook_NtQuerySystemInformation(ULONG cls, PVOID buf, ULONG len, PULONG ret) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_NtQuerySystemInformation real = (PFN_NtQuerySystemInformation)get_orig("NtQuerySystemInformation");
    NTSTATUS st = real ? real(cls, buf, len, ret) : (NTSTATUS)0xC0000001;
    log_msg("CALL NtQuerySystemInformation caller=%s cls=%lu len=%lu st=%08lx", c, (unsigned long)cls, (unsigned long)len, (unsigned long)st);
    return st;
}

static LONG WINAPI hook_RtlGetVersion(PRTL_OSVERSIONINFOW vi) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    PFN_RtlGetVersion real = (PFN_RtlGetVersion)get_orig("RtlGetVersion");
    LONG r = real ? real(vi) : -1;
    log_msg("CALL RtlGetVersion caller=%s ret=%ld ver=%lu.%lu.%lu", c, r, (unsigned long)(vi ? vi->dwMajorVersion : 0), (unsigned long)(vi ? vi->dwMinorVersion : 0), (unsigned long)(vi ? vi->dwBuildNumber : 0));
    return r;
}

// ---------- module IAT patching ----------
static int is_target_module(const wchar_t* modname) {
    static const wchar_t* names[] = {
        L"GameApp.exe", L"GameAppBase.dll", L"version.dll", L"ACE-Base64.dll",
        L"dbghelp.dll", L"ACE-Helper.exe", L"ACE-Setup64.exe", L"ACE-Service64.exe",
        L"Top-Kart.dll", L"Network.dll", L"SGuardAgent64.dll", L"CrashSight64.dll", NULL
    };
    for (int i = 0; names[i]; i++) if (_wcsicmp(modname, names[i]) == 0) return 1;
    return 0;
}

static int patch_module(BYTE* base, const wchar_t* modname, const wchar_t* modpath) {
    if (!base) return 0;
    {
        MEMORY_BASIC_INFORMATION mbi;
        if (VirtualQuery(base, &mbi, sizeof(mbi)) != sizeof(mbi)) return 0;
        if (mbi.State != MEM_COMMIT || mbi.Type != MEM_IMAGE || mbi.AllocationBase != base) return 0;
        IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
        if (dos->e_magic != IMAGE_DOS_SIGNATURE) return 0;
        IMAGE_NT_HEADERS64* nt = (IMAGE_NT_HEADERS64*)(base + dos->e_lfanew);
        if (nt->Signature != IMAGE_NT_SIGNATURE || nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC) return 0;
        IMAGE_DATA_DIRECTORY dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
        if (!dir.VirtualAddress || !dir.Size) return 0;
        IMAGE_IMPORT_DESCRIPTOR* imp = (IMAGE_IMPORT_DESCRIPTOR*)(base + dir.VirtualAddress);
        // pass 1: skip modules whose IAT still holds unresolved RVAs (manual/custom loader in progress)
        for (IMAGE_IMPORT_DESCRIPTOR* p = imp; p->Name; p++) {
            const char* dll = (const char*)(base + p->Name);
            IMAGE_THUNK_DATA64* oft = (IMAGE_THUNK_DATA64*)(base + (p->OriginalFirstThunk ? p->OriginalFirstThunk : p->FirstThunk));
            IMAGE_THUNK_DATA64* ft = (IMAGE_THUNK_DATA64*)(base + p->FirstThunk);
            for (; oft->u1.AddressOfData; oft++, ft++) {
                if (IMAGE_SNAP_BY_ORDINAL64(oft->u1.Ordinal)) continue;
                IMAGE_IMPORT_BY_NAME* ibn = (IMAGE_IMPORT_BY_NAME*)(base + (DWORD)oft->u1.AddressOfData);
                HEnt* e = find_hook((const char*)ibn->Name);
                if (!e || !e->hook) continue;
                ULONGLONG cur = ft->u1.Function;
                if ((ULONGLONG)e->hook != cur && cur < 0x100000000ULL) {
                    log_msg("SKIP unresolved %ls (%s!%s) cur=%p", modname, dll, ibn->Name, (void*)cur);
                    return 0;
                }
            }
        }
        int patched = 0;
        for (; imp->Name; imp++) {
            const char* dll = (const char*)(base + imp->Name);
            IMAGE_THUNK_DATA64* oft = (IMAGE_THUNK_DATA64*)(base + (imp->OriginalFirstThunk ? imp->OriginalFirstThunk : imp->FirstThunk));
            IMAGE_THUNK_DATA64* ft = (IMAGE_THUNK_DATA64*)(base + imp->FirstThunk);
            for (; oft->u1.AddressOfData; oft++, ft++) {
                if (IMAGE_SNAP_BY_ORDINAL64(oft->u1.Ordinal)) continue;
                IMAGE_IMPORT_BY_NAME* ibn = (IMAGE_IMPORT_BY_NAME*)(base + (DWORD)oft->u1.AddressOfData);
                const char* fname = (const char*)ibn->Name;
                HEnt* e = find_hook(fname);
                if (!e || !e->hook) continue;
                void* cur = (void*)ft->u1.Function;
                if (cur == e->hook) { patched++; continue; }
                if (!e->orig && cur) e->orig = (FARPROC)cur;
                DWORD oldp = 0;
                BOOL vp = VirtualProtect(&ft->u1.Function, sizeof(void*), PAGE_READWRITE, &oldp);
                if (vp) {
                    ULONGLONG hv = (ULONGLONG)e->hook;
                    SIZE_T written = 0;
                    SetLastError(0);
                    BOOL wok = WriteProcessMemory(GetCurrentProcess(), &ft->u1.Function, &hv, sizeof(hv), &written);
                    DWORD werr = GetLastError();
                    DWORD old2 = 0;
                    VirtualProtect(&ft->u1.Function, sizeof(void*), oldp, &old2);
                    if (wok && written == sizeof(hv)) {
                        patched++;
                        log_msg("IAT patched %ls (%s!%s) old=%p -> %p", modname, dll, fname, cur, e->hook);
                    } else {
                        log_msg("IAT WRITE FAILED mod=%ls dll=%s fn=%s ft=%p vp=1 oldp=%08lx wok=%d written=%lu err=%lu", modname, dll, fname, (void*)&ft->u1.Function, (unsigned long)oldp, (int)wok, (unsigned long)written, (unsigned long)werr);
                    }
                } else {
                    DWORD verr = GetLastError();
                    log_msg("IAT VP FAILED mod=%ls dll=%s fn=%s ft=%p err=%lu", modname, dll, fname, (void*)&ft->u1.Function, (unsigned long)verr);
                }
            }
        }
        return patched;
    }
}

static void scan_modules(void) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, GetCurrentProcessId());
    if (snap == INVALID_HANDLE_VALUE) return;
    MODULEENTRY32W me; me.dwSize = sizeof(me);
    if (Module32FirstW(snap, &me)) {
        do {
            if (me.modBaseAddr == g_self_base) continue;
            if (!is_target_module(me.szModule)) continue;
            wchar_t lower[MAX_PATH];
            wcsncpy(lower, me.szExePath, MAX_PATH - 1); lower[MAX_PATH - 1] = 0;
            CharLowerW(lower);
            // skip Windows system directories
            if (wcsstr(lower, L"\\windows\\system32\\") || wcsstr(lower, L"\\windows\\syswow64\\") || wcsstr(lower, L"\\windows\\winsxs\\") || wcsstr(lower, L"\\windows\\systemapps\\")) continue;
            patch_module((BYTE*)me.modBaseAddr, me.szModule, me.szExePath);
        } while (Module32NextW(snap, &me));
    }
    CloseHandle(snap);
}


// ---- native MinHook on ntdll exit paths ----
typedef VOID (NTAPI *N_RtlExitUserProcess_t)(NTSTATUS);
typedef NTSTATUS (NTAPI *N_NtTerminateProcess_t)(HANDLE, NTSTATUS);
static N_RtlExitUserProcess_t o_nt_RtlExitUserProcess = NULL;
static N_NtTerminateProcess_t o_nt_NtTerminateProcess = NULL;
static VOID NTAPI my_RtlExitUserProcess(NTSTATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    void* bt[16]; USHORT n = RtlCaptureStackBackTrace(0, 16, bt, NULL);
    char bts[420]; int pos = 0; bts[0] = 0;
    for (USHORT i = 0; i < n && i < 10 && pos < 300; i++) { char t[160]; fmt_addr(bt[i], t, sizeof t); pos += snprintf(bts + pos, sizeof(bts) - pos, "%s%s", i ? " | " : "", t); }
    log_msg("CALL RtlExitUserProcess caller=%s status=%08lx bt=%s", c, (unsigned long)st, bts);
    dbglog("EXIT RtlExitUserProcess st=%08lx", (unsigned long)st);
    if (o_nt_RtlExitUserProcess) o_nt_RtlExitUserProcess(st);
}
static NTSTATUS NTAPI my_NtTerminateProcess(HANDLE h, NTSTATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    void* bt[16]; USHORT n = RtlCaptureStackBackTrace(0, 16, bt, NULL);
    char bts[420]; int pos = 0; bts[0] = 0;
    for (USHORT i = 0; i < n && i < 10 && pos < 300; i++) { char t[160]; fmt_addr(bt[i], t, sizeof t); pos += snprintf(bts + pos, sizeof(bts) - pos, "%s%s", i ? " | " : "", t); }
    log_msg("CALL NtTerminateProcess caller=%s h=%p status=%08lx bt=%s", c, h, (unsigned long)st, bts);
    dbglog("EXIT NtTerminateProcess h=%p st=%08lx", h, (unsigned long)st);
    if (o_nt_NtTerminateProcess) return o_nt_NtTerminateProcess(h, st);
    return (NTSTATUS)0xC0000022L;
}
typedef NTSTATUS (NTAPI *N_LdrLoadDll_t)(PWSTR, PULONG, PUNICODE_STRING, PVOID*);
static N_LdrLoadDll_t o_nt_LdrLoadDll = NULL;
static NTSTATUS NTAPI my_LdrLoadDll(PWSTR path, PULONG flags, PUNICODE_STRING name, PVOID* out) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    char nb[520] = "(null)";
    if (name && name->Buffer) { int n = WideCharToMultiByte(CP_UTF8, 0, name->Buffer, name->Length / 2, nb, sizeof(nb) - 1, NULL, NULL); nb[n > 0 ? n : 0] = 0; }
    if (name && name->Buffer && wcsstr(name->Buffer, L"ACE-Base64.dll") && GetFileAttributesW(L"C:\\Windows\\Temp\\acestub\\ACE-Base64.dll") != INVALID_FILE_ATTRIBUTES) {
        wchar_t sp[] = L"C:\\Windows\\Temp\\acestub\\ACE-Base64.dll";
        UNICODE_STRING su; su.Buffer = sp; su.Length = (USHORT)(wcslen(sp) * 2); su.MaximumLength = su.Length + 2;
        NTSTATUS st2 = o_nt_LdrLoadDll ? o_nt_LdrLoadDll(path, flags, &su, out) : (NTSTATUS)0xC0000135L;
        log_msg("CALL LdrLoadDll caller=%s name=%s -> REDIRECT stub st=%08lx base=%p", c, nb, (unsigned long)st2, (out ? *out : NULL));
        return st2;
    }
    NTSTATUS st = 0; int dummy = 0; (void)dummy;
    dbglog("LDREXIT name=%s caller=%s", nb, c);
    if (wcsstr(name && name->Buffer ? name->Buffer : L"", L"GameAppBase.dll") != NULL) { dbglog("BEFORE o_LdrLoadDll GameAppBase caller=%s", c); dbglog_stack("BEFORE stack", __builtin_return_address(0), (void*)(&dummy)); }
    st = o_nt_LdrLoadDll ? o_nt_LdrLoadDll(path, flags, name, out) : (NTSTATUS)0xC0000135L;
    log_msg("CALL LdrLoadDll caller=%s name=%s -> st=%08lx base=%p", c, nb, (unsigned long)st, (out ? *out : NULL));
    dbglog("LDRLOAD_OK name=%s st=%08lx", nb, (unsigned long)st);
    return st;
}
typedef NTSTATUS (NTAPI *N_NtRaiseHardError_t)(NTSTATUS, ULONG, ULONG, PULONG_PTR, ULONG, PULONG);
static N_NtRaiseHardError_t o_nt_NtRaiseHardError = NULL;
static NTSTATUS NTAPI my_NtRaiseHardError(NTSTATUS st, ULONG np, ULONG mask, PULONG_PTR params, ULONG opt, PULONG resp) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    char p0[300] = "", p1[300] = "";
    if (params) {
        if ((mask & 1) && params[0]) { UNICODE_STRING* u = (UNICODE_STRING*)params[0]; if (u->Buffer && u->Length < 400) { int n = WideCharToMultiByte(CP_UTF8, 0, u->Buffer, u->Length/2, p0, sizeof(p0)-1, NULL, NULL); p0[n>0?n:0]=0; } else p0[0]=0; }
        if ((mask & 2) && np > 1 && params[1]) { UNICODE_STRING* u = (UNICODE_STRING*)params[1]; if (u->Buffer && u->Length < 400) { int n = WideCharToMultiByte(CP_UTF8, 0, u->Buffer, u->Length/2, p1, sizeof(p1)-1, NULL, NULL); p1[n>0?n:0]=0; } else p1[0]=0; }
    }
    log_msg("CALL NtRaiseHardError caller=%s status=%08lx np=%lu mask=%lx opt=%lu p0='%s' p1='%s'", c, (unsigned long)st, (unsigned long)np, (unsigned long)mask, (unsigned long)opt, p0, p1);
    log_stack("  HR BT");
    NTSTATUS r = o_nt_NtRaiseHardError ? o_nt_NtRaiseHardError(st, np, mask, params, opt, resp) : (NTSTATUS)0xC0000022L;
    log_msg("  NtRaiseHardError ret=%08lx", (unsigned long)r);
    return r;
}
typedef NTSTATUS (NTAPI *N_NtDevIoctl_t)(HANDLE, HANDLE, PVOID, PVOID, PVOID, ULONG, PVOID, ULONG, PVOID, ULONG);
static N_NtDevIoctl_t o_nt_NtDeviceIoControlFile = NULL;
static N_NtDevIoctl_t o_nt_NtFsControlFile = NULL;
static __thread int g_ioctl_busy = 0;
static NTSTATUS NTAPI my_NtDeviceIoControlFile(HANDLE h, HANDLE ev, PVOID apc, PVOID ctx, PVOID iosb, ULONG code, PVOID in, ULONG inlen, PVOID out, ULONG outlen) {
    if (g_ioctl_busy) return o_nt_NtDeviceIoControlFile ? o_nt_NtDeviceIoControlFile(h, ev, apc, ctx, iosb, code, in, inlen, out, outlen) : (NTSTATUS)0xC0000002L;
    g_ioctl_busy = 1;
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) {
        log_msg("CALL NtDeviceIoControlFile caller=%s %s code=%08lx inlen=%lu outlen=%lu", c, h == FAKE_ACE_DEV ? "FAKE_DEV" : "FAKE_DEV2", (unsigned long)code, (unsigned long)inlen, (unsigned long)outlen);
        log_hex("  IN", in, inlen);
        if (out && outlen) ZeroMemory(out, outlen);
        if (iosb) { *(ULONG*)iosb = 0; *((ULONG_PTR*)iosb + 1) = outlen; }
        g_ioctl_busy = 0;
        return 0;
    }
    NTSTATUS st = o_nt_NtDeviceIoControlFile ? o_nt_NtDeviceIoControlFile(h, ev, apc, ctx, iosb, code, in, inlen, out, outlen) : (NTSTATUS)0xC0000002L;
    log_msg("CALL NtDeviceIoControlFile caller=%s h=%p code=%08lx inlen=%lu outlen=%lu -> st=%08lx", c, h, (unsigned long)code, (unsigned long)inlen, (unsigned long)outlen, (unsigned long)st);
    if (out && outlen) log_hex("  OUT", out, outlen);
    g_ioctl_busy = 0;
    return st;
}
static NTSTATUS NTAPI my_NtFsControlFile(HANDLE h, HANDLE ev, PVOID apc, PVOID ctx, PVOID iosb, ULONG code, PVOID in, ULONG inlen, PVOID out, ULONG outlen) {
    if (g_ioctl_busy) return o_nt_NtFsControlFile ? o_nt_NtFsControlFile(h, ev, apc, ctx, iosb, code, in, inlen, out, outlen) : (NTSTATUS)0xC0000002L;
    g_ioctl_busy = 1;
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (h == FAKE_ACE_DEV || h == FAKE_ACE_DEV2) {
        log_msg("CALL NtFsControlFile caller=%s %s code=%08lx inlen=%lu outlen=%lu", c, h == FAKE_ACE_DEV ? "FAKE_DEV" : "FAKE_DEV2", (unsigned long)code, (unsigned long)inlen, (unsigned long)outlen);
        log_hex("  IN", in, inlen);
        if (out && outlen) ZeroMemory(out, outlen);
        if (iosb) { *(ULONG*)iosb = 0; *((ULONG_PTR*)iosb + 1) = outlen; }
        g_ioctl_busy = 0;
        return 0;
    }
    NTSTATUS st = o_nt_NtFsControlFile ? o_nt_NtFsControlFile(h, ev, apc, ctx, iosb, code, in, inlen, out, outlen) : (NTSTATUS)0xC0000002L;
    log_msg("CALL NtFsControlFile caller=%s h=%p code=%08lx inlen=%lu outlen=%lu -> st=%08lx", c, h, (unsigned long)code, (unsigned long)inlen, (unsigned long)outlen, (unsigned long)st);
    g_ioctl_busy = 0;
    return st;
}

// ---- Winsock connect/sendto redirect (offline local server 127.0.0.1:27015) ----
typedef int (WSAAPI *N_connect_t)(SOCKET, const struct sockaddr*, int);
typedef int (WSAAPI *N_sendto_t)(SOCKET, const char*, int, int, const struct sockaddr*, int);
static N_connect_t o_ws_connect = NULL;
static N_sendto_t o_ws_sendto = NULL;
static int is_redirect_port(unsigned short port) { return port >= 10000 && port <= 27015; }
static int WSAAPI my_ws_connect(SOCKET s, const struct sockaddr* name, int namelen) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (name && name->sa_family == AF_INET && namelen >= (int)sizeof(struct sockaddr_in)) {
        const struct sockaddr_in* in = (const struct sockaddr_in*)name;
        unsigned long ip = ntohl(in->sin_addr.s_addr);
        unsigned short port = ntohs(in->sin_port);
        int loop_redirect = (ip == 0x7f000001UL && port == 27015 && g_cfg_redirect_port != 27015);
        if (((ip != 0x7f000001UL && ip != 0 && is_redirect_port(port)) || loop_redirect)) {
            struct sockaddr_in n; ZeroMemory(&n, sizeof n);
            n.sin_family = AF_INET; n.sin_port = htons((unsigned short)g_cfg_redirect_port); n.sin_addr.s_addr = htonl(0x7f000001UL);
            log_msg("CALL connect REDIRECT caller=%s s=%llu orig=%lu.%lu.%lu.%lu:%u -> 127.0.0.1:%d", c, (unsigned long long)s,
                (ip >> 24) & 255, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255, port, g_cfg_redirect_port);
            return o_ws_connect ? o_ws_connect(s, (const struct sockaddr*)&n, (int)sizeof n) : SOCKET_ERROR;
        }
        log_msg("CALL connect caller=%s s=%llu dst=%lu.%lu.%lu.%lu:%u", c, (unsigned long long)s,
            (ip >> 24) & 255, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255, port);
    } else if (name && name->sa_family == AF_INET6) {
        const struct sockaddr_in6* in6 = (const struct sockaddr_in6*)name;
        unsigned short port = ntohs(in6->sin6_port);
        log_msg("CALL connect caller=%s s=%llu dst=[AF_INET6]:%u", c, (unsigned long long)s, port);
        if (is_redirect_port(port)) {
            struct sockaddr_in n; ZeroMemory(&n, sizeof n);
            n.sin_family = AF_INET; n.sin_port = htons((unsigned short)g_cfg_redirect_port); n.sin_addr.s_addr = htonl(0x7f000001UL);
            log_msg("CALL connect REDIRECT6 caller=%s -> 127.0.0.1:%d", c, g_cfg_redirect_port);
            return o_ws_connect ? o_ws_connect(s, (const struct sockaddr*)&n, (int)sizeof n) : SOCKET_ERROR;
        }
    } else {
        log_msg("CALL connect caller=%s s=%llu family=%d", c, (unsigned long long)s, name ? (int)name->sa_family : -1);
    }
    return o_ws_connect ? o_ws_connect(s, name, namelen) : SOCKET_ERROR;
}
static int WSAAPI my_ws_sendto(SOCKET s, const char* buf, int len, int flags, const struct sockaddr* to, int tolen) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    if (to && to->sa_family == AF_INET && tolen >= (int)sizeof(struct sockaddr_in)) {
        const struct sockaddr_in* in = (const struct sockaddr_in*)to;
        unsigned long ip = ntohl(in->sin_addr.s_addr);
        unsigned short port = ntohs(in->sin_port);
        int loop_redirect = (ip == 0x7f000001UL && port == 27015 && g_cfg_redirect_port != 27015);
        if (((ip != 0x7f000001UL && ip != 0 && is_redirect_port(port)) || loop_redirect)) {
            struct sockaddr_in n; ZeroMemory(&n, sizeof n);
            n.sin_family = AF_INET; n.sin_port = htons((unsigned short)g_cfg_redirect_port); n.sin_addr.s_addr = htonl(0x7f000001UL);
            log_msg("CALL sendto REDIRECT caller=%s s=%llu orig=%lu.%lu.%lu.%lu:%u len=%d -> 127.0.0.1:%d", c, (unsigned long long)s,
                (ip >> 24) & 255, (ip >> 16) & 255, (ip >> 8) & 255, ip & 255, port, len, g_cfg_redirect_port);
            return o_ws_sendto ? o_ws_sendto(s, buf, len, flags, (const struct sockaddr*)&n, (int)sizeof n) : SOCKET_ERROR;
        }
    }
    return o_ws_sendto ? o_ws_sendto(s, buf, len, flags, to, tolen) : SOCKET_ERROR;
}

// ---- plaintext game logger hook (GameApp global logger vtable slot +0x10) ----
static CRITICAL_SECTION g_game_log_cs;
static int g_game_log_cs_init = 0;
static HANDLE g_game_log_h = INVALID_HANDLE_VALUE;
static volatile LONG g_game_log_lines = 0;
static volatile LONG g_state_log_lines = 0;
static void* g_game_log_orig = NULL;
static void __cdecl my_game_log(void* self, int level, const char* file, int line, const char* fmt, ...) {
    (void)self;
    if (!fmt) return;
    LONG n = InterlockedIncrement(&g_game_log_lines);
    if (n > 150000) return;
    char msg[1536]; msg[0] = 0;
    va_list ap; va_start(ap, fmt);
    vsnprintf(msg, sizeof msg, fmt, ap);
    va_end(ap);
    if (strncmp(msg, "state = ", 8) == 0) {
        LONG sn = InterlockedIncrement(&g_state_log_lines);
        if (sn <= 4 || sn == 100 || (sn % 1000) == 0) {
            log_msg("STATE_LOG #%ld tid=%lu msg=%s", sn, (unsigned long)GetCurrentThreadId(), msg);
            void* bt[20];
            USHORT nf = RtlCaptureStackBackTrace(0, 20, bt, NULL);
            for (USHORT bi = 0; bi < nf; bi++) {
                char bc[180];
                fmt_addr(bt[bi], bc, sizeof bc);
                log_msg("  STATE_BT #%ld[%u]=%s", sn, (unsigned)bi, bc);
            }
        }
    }
    const char* base = file ? file : "";
    const char* slash = strrchr(base, '\\'); if (slash) base = slash + 1;
    char out[1800];
    int len = snprintf(out, sizeof out, "[%lu][L%d][%s:%d] %s\r\n", (unsigned long)GetCurrentThreadId(), level, base, line, msg);
    if (len <= 0) return;
    if (g_game_log_cs_init) EnterCriticalSection(&g_game_log_cs);
    if (g_game_log_h != INVALID_HANDLE_VALUE) { DWORD w; WriteFile(g_game_log_h, out, (DWORD)strlen(out), &w, NULL); }
    if (g_game_log_cs_init) LeaveCriticalSection(&g_game_log_cs);
}
static void install_game_log_hook(void) {
    InitializeCriticalSection(&g_game_log_cs);
    g_game_log_cs_init = 1;
    g_game_log_h = CreateFileA("C:\\Windows\\Temp\\game_plain.log", FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    BYTE* base = (BYTE*)GetModuleHandleW(NULL);
    if (!base || base[0] != 'M' || base[1] != 'Z') { log_msg("=== game log hook: bad base %p", base); return; }
    void** slot = (void**)(base + 0x841b0 + 0x10);
    DWORD old = 0;
    if (!VirtualProtect(slot, sizeof(void*), PAGE_READWRITE, &old)) { log_msg("=== game log hook: VirtualProtect fail %lu", GetLastError()); return; }
    g_game_log_orig = *slot;
    *slot = (void*)&my_game_log;
    VirtualProtect(slot, sizeof(void*), old, &old);
    FlushInstructionCache(GetCurrentProcess(), slot, sizeof(void*));
    log_msg("=== game log hook installed base=%p slot=%p orig=%p hook=%p file=%p", base, slot, g_game_log_orig, (void*)&my_game_log, g_game_log_h);
}

// ---- WM_TIMER storm workaround: the game's main loop only renders when PeekMessage returns 0 ----
typedef BOOL (WINAPI *PeekMessageW_t)(LPMSG, HWND, UINT, UINT, UINT);
typedef BOOL (WINAPI *PeekMessageA_t)(LPMSG, HWND, UINT, UINT, UINT);
typedef UINT_PTR (WINAPI *SetTimer_t)(HWND, UINT_PTR, UINT, TIMERPROC);
typedef BOOL (WINAPI *KillTimer_t)(HWND, UINT_PTR);
typedef LRESULT (WINAPI *DispatchMessageW_t)(const MSG*);
typedef LRESULT (WINAPI *DispatchMessageA_t)(const MSG*);
static PeekMessageW_t o_PeekMessageW = NULL;
static PeekMessageA_t o_PeekMessageA = NULL;
static SetTimer_t o_SetTimer = NULL;
static KillTimer_t o_KillTimer = NULL;
static DispatchMessageW_t o_DispatchMessageW = NULL;
static DispatchMessageA_t o_DispatchMessageA = NULL;
static volatile LONG g_timer_seen = 0;
static volatile LONG g_timer_dropped = 0;
static volatile LONG g_other_seen = 0;
static volatile LONG g_dispatch_seen = 0;
static BOOL handle_peek_timer(LPMSG m) {
    if (!m) return TRUE;
    if (m->message != WM_TIMER) {
        LONG o = InterlockedIncrement(&g_other_seen);
        dbglog("PEEK OTHER msg=%04x hwnd=%p wp=%llx lp=%llx other=%ld", m->message, m->hwnd, (unsigned long long)m->wParam, (unsigned long long)m->lParam, o);
        if (o <= 400) log_msg("PEEK OTHER msg=%04x hwnd=%p wp=%llx lp=%llx other=%ld", m->message, m->hwnd, (unsigned long long)m->wParam, (unsigned long long)m->lParam, o);
        return TRUE;
    }
    LONG n = InterlockedIncrement(&g_timer_seen);
    if (n <= 20 || (n % 5000) == 0)
        log_msg("PEEK WM_TIMER hwnd=%p id=%llx seen=%ld", m->hwnd, (unsigned long long)m->wParam, n);
    return TRUE;
}
static BOOL WINAPI my_PeekMessageW(LPMSG m, HWND h, UINT mn, UINT mx, UINT rm) {
    BOOL r = o_PeekMessageW ? o_PeekMessageW(m, h, mn, mx, rm) : FALSE;
    if (!r) return r;
    return handle_peek_timer(m);
}
static BOOL WINAPI my_PeekMessageA(LPMSG m, HWND h, UINT mn, UINT mx, UINT rm) {
    BOOL r = o_PeekMessageA ? o_PeekMessageA(m, h, mn, mx, rm) : FALSE;
    if (!r) return r;
    return handle_peek_timer(m);
}
static UINT_PTR WINAPI my_SetTimer(HWND h, UINT_PTR id, UINT elapse, TIMERPROC proc) {
    UINT_PTR r = o_SetTimer ? o_SetTimer(h, id, elapse, proc) : 0;
    dbglog("SetTimer h=%p id=%llx elapse=%u r=%llx", h, (unsigned long long)id, elapse, (unsigned long long)r);
    log_msg("CALL SetTimer hwnd=%p id=%llx elapse=%u proc=%p -> %llx", h, (unsigned long long)id, elapse, proc, (unsigned long long)r);
    return r;
}
static BOOL WINAPI my_KillTimer(HWND h, UINT_PTR id) {
    BOOL r = o_KillTimer ? o_KillTimer(h, id) : FALSE;
    log_msg("CALL KillTimer hwnd=%p id=%llx -> %d", h, (unsigned long long)id, (int)r);
    return r;
}
static LRESULT WINAPI my_DispatchMessageW(const MSG* m) {
    ULONGLONG t0 = GetTickCount64();
    LRESULT r = o_DispatchMessageW ? o_DispatchMessageW(m) : 0;
    ULONGLONG dt = GetTickCount64() - t0;
    LONG n = InterlockedIncrement(&g_dispatch_seen);
    if (n <= 80 || (n % 2000) == 0 || dt >= 50)
        log_msg("DISPATCH #%ld msg=%04x hwnd=%p wp=%llx lp=%llx -> %lld dt=%llu", n, m ? m->message : 0, m ? m->hwnd : 0, m ? (unsigned long long)m->wParam : 0, m ? (unsigned long long)m->lParam : 0, (long long)r, dt);
    return r;
}
static volatile LONG g_dispatch_other = 0;
static LRESULT WINAPI my_DispatchMessageA(const MSG* m) {
    ULONGLONG t0 = GetTickCount64();
    LRESULT r = o_DispatchMessageA ? o_DispatchMessageA(m) : 0;
    ULONGLONG dt = GetTickCount64() - t0;
    LONG n = InterlockedIncrement(&g_dispatch_seen);
    if (m && m->message != WM_TIMER) {
        LONG o = InterlockedIncrement(&g_dispatch_other);
        dbglog("DISPATCHA-OTHER msg=%04x hwnd=%p wp=%llx dt=%llu", m->message, m->hwnd, (unsigned long long)m->wParam, dt);
        if (o <= 400 || dt >= 50)
            log_msg("DISPATCHA-OTHER #%ld msg=%04x hwnd=%p wp=%llx lp=%llx -> %lld dt=%llu", n, m->message, m->hwnd, (unsigned long long)m->wParam, (unsigned long long)m->lParam, (long long)r, dt);
    } else if (n <= 80 || (n % 5000) == 0 || dt >= 50) {
        log_msg("DISPATCHA #%ld msg=%04x hwnd=%p wp=%llx lp=%llx -> %lld dt=%llu", n, m ? m->message : 0, m ? m->hwnd : 0, m ? (unsigned long long)m->wParam : 0, m ? (unsigned long long)m->lParam : 0, (long long)r, dt);
    }
    return r;
}

static void install_native_hooks(void) {
    MH_STATUS ms = MH_Initialize();
    HMODULE nt = GetModuleHandleW(L"ntdll.dll");
    void* p1 = nt ? (void*)GetProcAddress(nt, "RtlExitUserProcess") : NULL;
    void* p2 = nt ? (void*)GetProcAddress(nt, "NtTerminateProcess") : NULL;
    void* p3 = nt ? (void*)GetProcAddress(nt, "LdrLoadDll") : NULL;
    void* p4 = nt ? (void*)GetProcAddress(nt, "NtRaiseHardError") : NULL;
    void* p5 = nt ? (void*)GetProcAddress(nt, "NtDeviceIoControlFile") : NULL;
    void* p6 = nt ? (void*)GetProcAddress(nt, "NtFsControlFile") : NULL;
    log_msg("=== native hooks: MH_Initialize=%d RtlExitUserProcess=%p NtTerminateProcess=%p LdrLoadDll=%p NtRaiseHardError=%p NtDeviceIoControlFile=%p NtFsControlFile=%p", (int)ms, p1, p2, p3, p4, p5, p6);
    if (p1) { MH_STATUS s = MH_CreateHook(p1, (void*)&my_RtlExitUserProcess, (void**)&o_nt_RtlExitUserProcess); log_msg("=== MH_CreateHook RtlExitUserProcess -> %d", (int)s); }
    if (p2) { MH_STATUS s = MH_CreateHook(p2, (void*)&my_NtTerminateProcess, (void**)&o_nt_NtTerminateProcess); log_msg("=== MH_CreateHook NtTerminateProcess -> %d", (int)s); }
    if (p3) { MH_STATUS s = MH_CreateHook(p3, (void*)&my_LdrLoadDll, (void**)&o_nt_LdrLoadDll); log_msg("=== MH_CreateHook LdrLoadDll -> %d", (int)s); }
    if (p4) { MH_STATUS s = MH_CreateHook(p4, (void*)&my_NtRaiseHardError, (void**)&o_nt_NtRaiseHardError); log_msg("=== MH_CreateHook NtRaiseHardError -> %d", (int)s); }
    if (p5) { MH_STATUS s = MH_CreateHook(p5, (void*)&my_NtDeviceIoControlFile, (void**)&o_nt_NtDeviceIoControlFile); log_msg("=== MH_CreateHook NtDeviceIoControlFile -> %d", (int)s); }
    if (p6) { MH_STATUS s = MH_CreateHook(p6, (void*)&my_NtFsControlFile, (void**)&o_nt_NtFsControlFile); log_msg("=== MH_CreateHook NtFsControlFile -> %d", (int)s); }
    HMODULE ws = GetModuleHandleW(L"ws2_32.dll"); if (!ws) ws = LoadLibraryW(L"ws2_32.dll");
    void* pc = ws ? (void*)GetProcAddress(ws, "connect") : NULL;
    void* ps = ws ? (void*)GetProcAddress(ws, "sendto") : NULL;
    log_msg("=== native hooks: ws2_32=%p connect=%p sendto=%p", ws, pc, ps);
    if (pc) { MH_STATUS s = MH_CreateHook(pc, (void*)&my_ws_connect, (void**)&o_ws_connect); log_msg("=== MH_CreateHook connect -> %d", (int)s); }
    if (ps) { MH_STATUS s = MH_CreateHook(ps, (void*)&my_ws_sendto, (void**)&o_ws_sendto); log_msg("=== MH_CreateHook sendto -> %d", (int)s); }
    HMODULE u32 = GetModuleHandleW(L"user32.dll"); if (!u32) u32 = LoadLibraryW(L"user32.dll");
    void* ppmw = u32 ? (void*)GetProcAddress(u32, "PeekMessageW") : NULL;
    void* ppma = u32 ? (void*)GetProcAddress(u32, "PeekMessageA") : NULL;
    void* pst = u32 ? (void*)GetProcAddress(u32, "SetTimer") : NULL;
    void* pkt = u32 ? (void*)GetProcAddress(u32, "KillTimer") : NULL;
    void* pdmw = u32 ? (void*)GetProcAddress(u32, "DispatchMessageW") : NULL;
    void* pdma = u32 ? (void*)GetProcAddress(u32, "DispatchMessageA") : NULL;
    log_msg("=== native hooks: user32=%p PeekMessageW=%p PeekMessageA=%p SetTimer=%p KillTimer=%p DispatchMessageW=%p DispatchMessageA=%p", u32, ppmw, ppma, pst, pkt, pdmw, pdma);
    if (ppmw) { MH_STATUS s = MH_CreateHook(ppmw, (void*)&my_PeekMessageW, (void**)&o_PeekMessageW); log_msg("=== MH_CreateHook PeekMessageW -> %d", (int)s); }
    if (ppma) { MH_STATUS s = MH_CreateHook(ppma, (void*)&my_PeekMessageA, (void**)&o_PeekMessageA); log_msg("=== MH_CreateHook PeekMessageA -> %d", (int)s); }
    if (pst) { MH_STATUS s = MH_CreateHook(pst, (void*)&my_SetTimer, (void**)&o_SetTimer); log_msg("=== MH_CreateHook SetTimer -> %d", (int)s); }
    if (pkt) { MH_STATUS s = MH_CreateHook(pkt, (void*)&my_KillTimer, (void**)&o_KillTimer); log_msg("=== MH_CreateHook KillTimer -> %d", (int)s); }
    if (pdmw) { MH_STATUS s = MH_CreateHook(pdmw, (void*)&my_DispatchMessageW, (void**)&o_DispatchMessageW); log_msg("=== MH_CreateHook DispatchMessageW -> %d", (int)s); }
    if (pdma) { MH_STATUS s = MH_CreateHook(pdma, (void*)&my_DispatchMessageA, (void**)&o_DispatchMessageA); log_msg("=== MH_CreateHook DispatchMessageA -> %d", (int)s); }
    ms = MH_EnableHook(MH_ALL_HOOKS);
    log_msg("=== MH_EnableHook -> %d", (int)ms);
}

typedef void (__fastcall *FrameUpdate_t)(void* self);
static FrameUpdate_t o_FrameUpdate = NULL;
static volatile LONG g_frame_calls = 0;
static void* probe_main_player(void** out_obj, void** out_vt2);
typedef int (__fastcall *NxCreate_t)(void* self, void* a2, int a3, int a4);
static NxCreate_t o_NxCreate = NULL;
static volatile LONG g_nxcreate_calls = 0;
static int __fastcall my_NxCreate(void* self, void* a2, int a3, int a4) {
    LONG n = InterlockedIncrement(&g_nxcreate_calls);
    log_msg("NX CREATE PLAYER #%ld self=%p a2=%p a3=%d a4=%d", n, self, a2, a3, a4);
    int r = o_NxCreate ? o_NxCreate(self, a2, a3, a4) : 0;
    log_msg("NX CREATE PLAYER #%ld ret=%d field138=%p", n, r, self ? *(void**)((char*)self + 0x138) : NULL);
    return r;
}
typedef void* (__fastcall *LuaBridge_t)(void* a, void* b, void* c, void* d);
static LuaBridge_t o_LuaBridge = NULL;
static volatile LONG g_luabridge_calls = 0;
static void* __fastcall my_LuaBridge(void* a, void* b, void* c, void* d) {
    LONG n = InterlockedIncrement(&g_luabridge_calls);
    log_msg("LUA BRIDGE #%ld a=%p b=%p c=%p d=%p", n, a, b, c, d);
    void* r = o_LuaBridge ? o_LuaBridge(a, b, c, d) : NULL;
    log_msg("LUA BRIDGE #%ld ret=%p", n, r);
    return r;
}
typedef int (__fastcall *CreateOther_t)(void* self);
static CreateOther_t o_CreateOther = NULL;
static volatile LONG g_createother_calls = 0;
static int __fastcall my_CreateOther(void* self) {
    LONG n = InterlockedIncrement(&g_createother_calls);
    log_msg("CREATEOTHER ENTER #%ld self=%p", n, self);
    int r = o_CreateOther ? o_CreateOther(self) : 0;
    void* obj = NULL, *vt2 = NULL;
    void* res = probe_main_player(&obj, &vt2);
    log_msg("CREATEOTHER LEAVE #%ld ret=%d obj=%p vt2=%p mainplayer=%p", n, r, obj, vt2, res);
    return r;
}
static void* volatile g_login_pkt = NULL;
static volatile LONG g_login_injected = 0;
static void* volatile g_tk_self = NULL;
typedef int (__fastcall *TkRecv_t)(void* self, int type, int msgid, unsigned flag, void* a5, void* a6, void* a7, void* a8);
static TkRecv_t o_TkRecv = NULL;
static volatile LONG g_tkrecv_calls = 0;
static int __fastcall my_TkRecv(void* self, int type, int msgid, unsigned flag, void* a5, void* a6, void* a7, void* a8) {
    LONG n = InterlockedIncrement(&g_tkrecv_calls);
    if (!g_tk_self) g_tk_self = self;
    if (n <= 200 || msgid == 100) log_msg("TK ONRECV #%ld type=%d msgid=%d flag=%u", n, type, msgid, flag);
    int r = o_TkRecv ? o_TkRecv(self, type, msgid, flag, a5, a6, a7, a8) : (int)0x80004001;
    if (msgid == 100) log_msg("TK ONRECV msgid=100 ret=%08x", (unsigned)r);
    return r;
}
typedef int (__fastcall *TkMsg100_t)(void* a, int msgid, void* pkt);
static TkMsg100_t o_TkMsg100 = NULL;
static int __fastcall my_TkMsg100(void* a, int msgid, void* pkt) {
    log_msg("TK HANDLER100 enter a=%p msgid=%d pkt=%p", a, msgid, pkt);
    int r = o_TkMsg100 ? o_TkMsg100(a, msgid, pkt) : 0;
    log_msg("TK HANDLER100 leave ret=%d", r);
    return r;
}
typedef int (__fastcall *Tk437_t)(void* player, void* pkt);
static Tk437_t o_Tk437 = NULL;
static int __fastcall my_Tk437(void* player, void* pkt) {
    if (pkt) {
        unsigned char* b = (unsigned char*)pkt;
        unsigned uin = *(unsigned int*)b;
        unsigned cnt = *(unsigned short*)(b + 4);
        log_msg("TK437 enter player=%p pkt=%p uin=%u count=%u raw=%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x",
                player, pkt, uin, cnt, b[0],b[1],b[2],b[3],b[4],b[5],b[6],b[7],
                b[8],b[9],b[10],b[11],b[12],b[13],b[14],b[15]);
    } else {
        log_msg("TK437 enter player=%p pkt=NULL", player);
    }
    int r = o_Tk437 ? o_Tk437(player, pkt) : 0;
    log_msg("TK437 leave ret=%d", r);
    return r;
}
typedef long long (__fastcall *OnMsg_t)(void* self, void* hwnd, unsigned int msg, unsigned long long wp, void* lp);
static OnMsg_t o_TopKartOnMessage = NULL;
typedef int (__fastcall *Dec437_t)(void* out, void* body, unsigned len);
static Dec437_t o_Dec437 = NULL;
static volatile LONG g_dec437_n = 0;
static int __fastcall my_Dec437(void* out, void* body, unsigned len) {
    LONG n = InterlockedIncrement(&g_dec437_n);
    if (n <= 8 && body) {
        unsigned char* b = (unsigned char*)body;
        unsigned bl = len < 24 ? len : 24;
        char hex[80]; int p = 0;
        for (unsigned i = 0; i < bl && p < 70; i++) p += snprintf(hex + p, sizeof(hex) - p, "%02x", b[i]);
        hex[p] = 0;
        log_msg("DEC437-IN #%ld out=%p body=%p len=%u bytes=%s", n, out, body, len, hex);
    }
    int r = o_Dec437 ? o_Dec437(out, body, len) : 0;
    if (n <= 8 && out) {
        unsigned char* o = (unsigned char*)out;
        log_msg("DEC437-OUT #%ld ret=%d uin=%u count=%u raw=%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x",
                n, r, *(unsigned int*)o, *(unsigned short*)(o + 4),
                o[0],o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8],o[9],o[10],o[11]);
    }
    return r;
}
static OnMsg_t o_CGameMainMsg = NULL;
static volatile LONG g_tkmsg_calls = 0;
static volatile LONG g_cgmsg_calls = 0;
typedef int (__fastcall *NetDispatch_t)(int msgid, void* buf, unsigned int len, void* extra, void* a5, void* a6, int a7);
static NetDispatch_t o_NetDispatch = NULL;
static volatile LONG g_net_calls = 0;
typedef int (__fastcall *InnerDispatch_t)(void* a, void* b, void* c, void* d);
static InnerDispatch_t o_InnerDispatch = NULL;
static volatile LONG g_inner_calls = 0;
typedef char (__fastcall *NetDeliver_t)(void* self, void* a2, void* msg, void* a4);
static NetDeliver_t o_NetDeliver = NULL;
static volatile LONG g_deliver_calls = 0;
static void* probe_main_player(void** out_obj, void** out_vt2) {
    HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
    void* cgm = tk ? *(void**)((char*)tk + 0x2134038) : NULL;
    void* obj = NULL, *vt2 = NULL, *res = NULL;
    if (cgm) {
        void* iface = (char*)cgm + 0x1d8;
        void* vt = *(void**)iface;
        void* fn68 = vt ? *(void**)((char*)vt + 0x68) : NULL;
        if (fn68) {
            typedef void* (__fastcall *G_t)(void*);
            obj = ((G_t)fn68)(iface);
            vt2 = obj ? *(void**)obj : NULL;
            void* fn208 = vt2 ? *(void**)((char*)vt2 + 0x208) : NULL;
            if (obj && fn208) res = ((G_t)fn208)(obj);
        }
    }
    if (out_obj) *out_obj = obj;
    if (out_vt2) *out_vt2 = vt2;
    return res;
}
static char __fastcall my_NetDeliver(void* self, void* a2, void* msg, void* a4) {
    LONG n = InterlockedIncrement(&g_deliver_calls);
    int mid0 = msg ? (int)*(short*)msg : -1;
    if (mid0 == 130) {
        void* obj = NULL, *vt2 = NULL;
        void* res = probe_main_player(&obj, &vt2);
        if (!res) { log_msg("SKIP msgid 130 (CResponseChangeItemStatus) main player NULL obj=%p vt2=%p", obj, vt2); return 0; }
        log_msg("ALLOW msgid 130 main player=%p", res);
    }
    if (n <= 12 || (n % 50) == 0) {
        void* iface = *(void**)((char*)self + 0x80);
        void* vt = iface ? *(void**)iface : NULL;
        void* fn = vt ? *(void**)((char*)vt + 0x30) : NULL;
        int mid = msg ? (int)*(short*)msg : -1;
        unsigned int fl = a4 ? *(unsigned char*)((char*)a4 + 0x4cf20) : 0xffffffffu;
        log_msg("NET DELIVER #%ld self=%p msg=%p msgid=%d a4=%p flag4cf20=%u iface=%p vt=%p slot30=%p", n, self, msg, mid, a4, fl, iface, vt, fn);
    }
    char r = o_NetDeliver ? o_NetDeliver(self, a2, msg, a4) : 1;
    if (n <= 20) log_msg("NET DELIVER #%ld msgid=%d ret=%d", n, msg ? (int)*(short*)msg : -1, (int)r);
    if (mid0 == 100 && g_tk_self && a4) {
        HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
        typedef int (__fastcall *TkDispatch_t)(void*, int, int, void*, int, void*, void*);
        TkDispatch_t disp = tk ? (TkDispatch_t)((char*)tk + 0x760b80) : NULL;
        LONG inj = InterlockedIncrement(&g_login_injected);
        log_msg("INJECT#%ld msgid=100 tk_self=%p pkt=%p", inj, g_tk_self, a4);
        int ir = disp ? disp(g_tk_self, 100, 2, a4, 0, NULL, NULL) : (int)0x80004001;
        log_msg("INJECT#%ld msgid=100 ret=%08x", inj, (unsigned)ir);
    }
    return r;
}
typedef char (__fastcall *IfaceDispatch_t)(void*, int, int, int, void*, void*, void*, void*);
static IfaceDispatch_t o_IfaceDispatch = NULL;
static volatile LONG g_ifd_calls = 0;
static char __fastcall my_IfaceDispatch(void* iface, int type, int msgid, int flag, void* a5, void* a6, void* a7, void* a8) {
    LONG n = InterlockedIncrement(&g_ifd_calls);
    if (n <= 30 || msgid == 100) log_msg("IFACE DISPATCH #%ld iface=%p type=%d msgid=%d flag=%d", n, iface, type, msgid, flag);
    return o_IfaceDispatch ? o_IfaceDispatch(iface, type, msgid, flag, a5, a6, a7, a8) : 1;
}
typedef char (__fastcall *NetBroadcast_t)(void* vecObj, int type, int msgid, int flag, void*, void*, void*, void*);
static NetBroadcast_t o_NetBroadcast = NULL;
static volatile LONG g_bc_calls = 0;
static char __fastcall my_NetBroadcast(void* vecObj, int type, int msgid, int flag, void* a5, void* a6, void* a7, void* a8) {
    LONG n = InterlockedIncrement(&g_bc_calls);
    if (n <= 30 || msgid == 100) log_msg("NET BROADCAST #%ld vec=%p cnt=%d type=%d msgid=%d flag=%d", n, vecObj, vecObj ? *(int*)((char*)vecObj + 0x10) : -1, type, msgid, flag);
    return o_NetBroadcast ? o_NetBroadcast(vecObj, type, msgid, flag, a5, a6, a7, a8) : 0;
}
typedef int (__fastcall *NetTask_t)(void*, void*, unsigned int);
static NetTask_t o_NetTask = NULL;
static volatile LONG g_nettask_calls = 0;
static volatile LONG g_nettask_dumps = 0;
static int __fastcall my_NetTask(void* self, void* buf, unsigned int len) {
    LONG n = InterlockedIncrement(&g_nettask_calls);
    if (len > 10000 && g_nettask_dumps < 3) {
        char path[96]; snprintf(path, sizeof(path), "C:\\Windows\\Temp\\netbuf_%ld.bin", (long)++g_nettask_dumps);
        FILE* f = fopen(path, "wb");
        if (f) { fwrite(buf, 1, len, f); fclose(f); log_msg("DUMP NETTASK #%ld len=%u -> %s", n, len, path); }
    }
    if (n <= 40 || (n % 200) == 0) log_msg("NET TASK #%ld self=%p buf=%p len=%u", n, self, buf, len);
    int r = o_NetTask ? o_NetTask(self, buf, len) : 0;
    if (n <= 40 || (n % 200) == 0) log_msg("NET TASK #%ld ret=%d", n, r);
    return r;
}
typedef char (__fastcall *NetSlot8_t)(void*, int, int);
static NetSlot8_t o_NetSlot8 = NULL;
static volatile LONG g_slot8_calls = 0;
static char __fastcall my_NetSlot8(void* iface, int type, int flag) {
    LONG n = InterlockedIncrement(&g_slot8_calls);
    if (n <= 60) log_msg("NET SLOT8 #%ld iface=%p type=%d flag=%d", n, iface, type, flag);
    return o_NetSlot8 ? o_NetSlot8(iface, type, flag) : 1;
}
typedef int (__fastcall *NetChk_t)(void*);
static NetChk_t o_NetChk = NULL;
static volatile LONG g_chk_calls = 0;
static int __fastcall my_NetChk(void* obj) {
    LONG n = InterlockedIncrement(&g_chk_calls);
    int r = o_NetChk ? o_NetChk(obj) : 0;
    if (n <= 40) log_msg("NET CHK #%ld obj=%p ret=%d", n, obj, r);
    return r;
}
static int __fastcall my_InnerDispatch(void* a, void* b, void* c, void* d) {
    LONG n = InterlockedIncrement(&g_inner_calls);
    unsigned short mid = 0, ilen = 0; unsigned char fl = 0;
    if (c) { mid = *(unsigned short*)((char*)c + 8); ilen = *(unsigned short*)((char*)c + 10); fl = *(unsigned char*)((char*)c + 0x7dd4); }
    if (n <= 80 || mid == 100) log_msg("INNER DISPATCH #%ld pkt=%p mid=%u len=%u fl=%u", n, c, (unsigned)mid, (unsigned)ilen, (unsigned)fl);
    if (c && mid == 100 && ilen > 0 && ilen < 0x10000) {
        HANDLE f = CreateFileA("C:\\Windows\\Temp\\inner_msg100.bin", GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (f != INVALID_HANDLE_VALUE) { DWORD wr = 0; WriteFile(f, (char*)c + 0xc, ilen, &wr, NULL); CloseHandle(f); }
    }
    int r = o_InnerDispatch ? o_InnerDispatch(a, b, c, d) : 0;
    if (mid == 100) log_msg("INNER DISPATCH mid=100 ret=%d", r);
    return r;
}
typedef int (__fastcall *NetDecode_t)(void*, void*, void*, void*);
static NetDecode_t o_NetDecode = NULL;
static volatile LONG g_decode_calls = 0;
static unsigned int net_chk_transform(unsigned int x) {
    HMODULE net = GetModuleHandleW(L"Network.dll");
    const unsigned char* tab = net ? (const unsigned char*)((char*)net + 0x572650) : NULL;
    unsigned char* p = (unsigned char*)&x;
    if (!tab) return 0;
    for (int i = 0; i < 4; i++) {
        unsigned char c = tab[p[i]];
        unsigned char a = (unsigned char)(((c & 0xd5) << 1) | ((c >> 1) & 0x55));
        c = tab[tab[a]];
        a = (unsigned char)(((c & 0xd5) << 1) | ((c >> 1) & 0x55));
        a = (unsigned char)(a + 0x76);
        a = (unsigned char)((a >> 5) | (a << 3));
        a = (unsigned char)(a + 0x4a);
        p[i] = a;
    }
    return x;
}
static int __fastcall my_NetDecode(void* self, void* pptr, void* end, void* outlen) {
    LONG n = InterlockedIncrement(&g_decode_calls);
    unsigned int raw_before = (self && n <= 10) ? *(unsigned int*)((char*)self + 0x3100a0) : 0;
    int r = o_NetDecode ? o_NetDecode(self, pptr, end, outlen) : -1;
    if (n <= 40) {
        unsigned int ol = outlen ? *(unsigned int*)outlen : 0;
        log_msg("NET DECODE #%ld self=%p in=%p end=%p outlen=%u ret=%d", n, self, pptr, end, ol, r);
        if (self && n <= 10) {
            HMODULE net = GetModuleHandleW(L"Network.dll");
            unsigned int raw = *(unsigned int*)((char*)self + 0x3100a0);
            unsigned char g = net ? *(unsigned char*)((char*)net + 0x5b309a) : 0;
            unsigned int pid = (unsigned int)GetCurrentProcessId();
            unsigned int want = pid ^ (g * 0x01010101u);
            log_msg("NET CHKVAL #%ld raw_before=%08x raw=%08x trans=%08x pid=%u g=%02x want=%08x", n, raw_before, raw, net_chk_transform(raw), pid, (unsigned)g, want);
        }
    }
    return r;
}
typedef void (__fastcall *NetExpand_t)(void*, void*);
static NetExpand_t o_NetExpand = NULL;
static volatile LONG g_expand_calls = 0;
static void __fastcall my_NetExpand(void* self, void* pkt) {
    LONG n = InterlockedIncrement(&g_expand_calls);
    if (o_NetExpand) o_NetExpand(self, pkt);
    if (pkt) g_login_pkt = pkt;
    unsigned int fl = pkt ? *(unsigned char*)((char*)pkt + 0x4cf20) : 0xffffffffu;
    log_msg("NET EXPAND #%ld self=%p pkt=%p flag4cf20=%u", n, self, pkt, fl);
    if (pkt && fl != 1) {
        *(unsigned char*)((char*)pkt + 0x4cf20) = 1;
        log_msg("FORCE flag4cf20=1 at pkt=%p", pkt);
    }
    if (pkt && n <= 20) {
        unsigned int v23 = pkt ? *(unsigned int*)((char*)pkt + 0x23) : 0;
        unsigned int v2d = pkt ? *(unsigned int*)((char*)pkt + 0x2d) : 0;
        unsigned int v4d1b3 = pkt ? *(unsigned int*)((char*)pkt + 0x4d1b3) : 0;
        log_msg("NET EXPAND fields #%ld pkt23=%08x pkt2d=%08x d4d1b3=%08x bit3=%u", n, v23, v2d, v4d1b3, (v4d1b3 >> 3) & 1);
        if (pkt && (v4d1b3 & 8)) {
            *(unsigned int*)((char*)pkt + 0x4d1b3) = v4d1b3 & ~8u;
            log_msg("CLEAR bit3 at pkt+0x4d1b3 (%08x -> %08x)", v4d1b3, v4d1b3 & ~8u);
        }
        HANDLE f = CreateFileA("C:\\Windows\\Temp\\expanded_msg100.bin", GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (f != INVALID_HANDLE_VALUE) { DWORD wr = 0; WriteFile(f, pkt, 0x4d791, &wr, NULL); CloseHandle(f); }
    }
}
static void dump_net100(const void* buf, unsigned int len) {
    HANDLE f = CreateFileA("C:\\Windows\\Temp\\net_msg100.bin", GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f != INVALID_HANDLE_VALUE) {
        DWORD wr = 0;
        if (buf && len) WriteFile(f, buf, len, &wr, NULL);
        CloseHandle(f);
    }
}
static int __fastcall my_NetDispatch(int msgid, void* buf, unsigned int len, void* extra, void* a5, void* a6, int a7) {
    LONG n = InterlockedIncrement(&g_net_calls);
    if (msgid == 100) {
        const unsigned char* b = (const unsigned char*)buf;
        log_msg("NET DISPATCH #%ld MSGID=100 buf=%p len=%u extra=%p head=%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x",
                n, buf, len, extra,
                b && len > 0 ? b[0] : 0, b && len > 1 ? b[1] : 0, b && len > 2 ? b[2] : 0, b && len > 3 ? b[3] : 0,
                b && len > 4 ? b[4] : 0, b && len > 5 ? b[5] : 0, b && len > 6 ? b[6] : 0, b && len > 7 ? b[7] : 0,
                b && len > 8 ? b[8] : 0, b && len > 9 ? b[9] : 0, b && len > 10 ? b[10] : 0, b && len > 11 ? b[11] : 0,
                b && len > 12 ? b[12] : 0, b && len > 13 ? b[13] : 0, b && len > 14 ? b[14] : 0, b && len > 15 ? b[15] : 0);
        dump_net100(buf, len);
    } else if (n <= 80 || msgid > 0x676) {
        log_msg("NET DISPATCH #%ld msgid=%d buf=%p len=%u extra=%p", n, msgid, buf, len, extra);
    }
    if (msgid == 28346 && buf && len && len < 0x20000) {
        HANDLE f = CreateFileA("C:\\Windows\\Temp\\net_msg28346.bin", GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (f != INVALID_HANDLE_VALUE) { DWORD wr = 0; WriteFile(f, buf, len, &wr, NULL); CloseHandle(f); }
    }
    int r = o_NetDispatch ? o_NetDispatch(msgid, buf, len, extra, a5, a6, a7) : 0;
    if (msgid == 100) log_msg("NET DISPATCH msgid=100 ret=%d", r);
    return r;
}
typedef int (__fastcall *ReqGameSrv_t)(void* self, int msgid, void* buf, int len,
    unsigned long long a5, unsigned long long a6, unsigned long long a7, unsigned long long a8, unsigned long long a9);
static ReqGameSrv_t o_ReqGameSrv = NULL;
static volatile LONG g_rgs_calls = 0;
static int __fastcall my_ReqGameSrv(void* self, int msgid, void* buf, int len,
    unsigned long long a5, unsigned long long a6, unsigned long long a7, unsigned long long a8, unsigned long long a9) {
    LONG n = InterlockedIncrement(&g_rgs_calls);
    if (n <= 150 || msgid == 0x1b5) {
        unsigned int fl = 0, gs = 0, st = 0, idx = 0, cnt = 0; void* head = NULL;
        if (self) {
            fl = *(unsigned char*)((char*)self + 0x3951c8);
            gs = *(unsigned char*)((char*)self + 0x2ca87d);
            st = *(unsigned int*)((char*)self + 0x2ca858);
            idx = *(unsigned int*)((char*)self + 0x2ca880);
            cnt = *(unsigned int*)((char*)self + 0x2ca850);
            head = *(void**)((char*)self + 0x2ca848);
        }
        log_msg("RGS #%ld self=%p msgid=%d buf=%p len=%d a5=%llx a6=%llx a7=%llx a8=%llx a9=%llx | flag3951c8=%u gs=%u st=%u idx=%u cnt=%u head=%p",
            n, self, msgid, buf, len, a5, a6, a7, a8, a9, fl, gs, st, idx, cnt, head);
    }
    /* v60: RequestGameServer bails out with S_FALSE (1) when byte self+0x3951c8 == 0.
       Force it to 1 so the request goes through the real GameSockSend path. */
    if (self && *(unsigned char*)((char*)self + 0x3951c8) == 0) {
        *(unsigned char*)((char*)self + 0x3951c8) = 1;
        log_msg("FORCE flag3951c8=1 at RGS #%ld msgid=%d", n, msgid);
    }
    int r = o_ReqGameSrv ? o_ReqGameSrv(self, msgid, buf, len, a5, a6, a7, a8, a9) : -1;
    if (n <= 150 || msgid == 0x1b5) log_msg("RGS-OUT #%ld msgid=%d ret=%08x", n, msgid, r);
    return r;
}
typedef int (__fastcall *GameSockSend_t)(void* self, int msgid, void* buf, int a4,
    unsigned long long a5, unsigned long long a6, unsigned long long a7, unsigned long long a8, unsigned long long a9);
static GameSockSend_t o_GameSockSend = NULL;
static volatile LONG g_gss_calls = 0;
static int __fastcall my_GameSockSend(void* self, int msgid, void* buf, int a4,
    unsigned long long a5, unsigned long long a6, unsigned long long a7, unsigned long long a8, unsigned long long a9) {
    LONG n = InterlockedIncrement(&g_gss_calls);
    if (n <= 80) log_msg("GSS #%ld self=%p msgid=%d buf=%p a4=%d a5=%llx a6=%llx a7=%llx a8=%llx a9=%llx", n, self, msgid, buf, a4, a5, a6, a7, a8, a9);
    int r = o_GameSockSend ? o_GameSockSend(self, msgid, buf, a4, a5, a6, a7, a8, a9) : 0;
    if (n <= 80) log_msg("GSS-OUT #%ld msgid=%d ret=%d", n, msgid, r);
    return r;
}
/* v61: raw packet send (Network.dll+0x3c3460, called by GameSockSend with built packet buf+len) */
typedef int (__fastcall *NetRawSend_t)(void* self, void* buf, int len, unsigned long long a4);
static NetRawSend_t o_NetRawSend = NULL;
static volatile LONG g_rawsend_calls = 0;
static int __fastcall my_NetRawSend(void* self, void* buf, int len, unsigned long long a4) {
    LONG n = InterlockedIncrement(&g_rawsend_calls);
    int r = o_NetRawSend ? o_NetRawSend(self, buf, len, a4) : 0;
    if (n <= 200) {
        char hx[220]; int k = 0; int m = len; unsigned char* p = (unsigned char*)buf;
        if (m > 56) m = 56;
        if (m < 0) m = 0;
        if (p) for (int i = 0; i < m && k < 200; i++) k += snprintf(hx + k, 200 - k, "%02x", p[i]);
        hx[k] = 0;
        log_msg("RAWSEND #%ld self=%p buf=%p len=%d a4=%llx ret=%d head=%s", n, self, buf, len, a4, r, hx);
    }
    return r;
}
/* v62: wrap decision (Network.dll+0x320630): returns nonzero => msgid wrapped into 0x6EBA (CNotifyEncryptedMsgPara) */
typedef int (__fastcall *WrapChk_t)(unsigned short msgid, int a2, void* a3, void* a4);
static WrapChk_t o_WrapChk = NULL;
static volatile LONG g_wrap_calls = 0;
static int __fastcall my_WrapChk(unsigned short msgid, int a2, void* a3, void* a4) {
    LONG n = InterlockedIncrement(&g_wrap_calls);
    int r = o_WrapChk ? o_WrapChk(msgid, a2, a3, a4) : 0;
    if (n <= 300) log_msg("WRAPCHK #%ld msgid=%u -> %d", n, (unsigned)msgid, r);
    if (msgid == 0x1b5) {
        log_msg("WRAP437 #%ld msgid=437 orig_ret=%d (inner encoded, plain emit via encoder hook)", n, r);
    }
    return r;
}
/* v63: encoder hook (Network.dll+0x2ed140): when wrapping msgid 437 into 0x6EBA, emit inner body as plain msgid 437 instead */
typedef int (__fastcall *Encoder_t)(unsigned int msgid, void* obj, void* buf, unsigned short* plen);
static Encoder_t o_Encoder = NULL;
static volatile LONG g_enc_calls = 0;
int __fastcall my_Enc437_C(unsigned int msgid, void* obj, void* buf, unsigned short* plen) {
    if (msgid != 0x6eba || !obj || !buf || !plen) return 0;
    unsigned short inner = *(unsigned short*)((char*)obj + 8);
    if (inner != 0x1b5) return 0;
    unsigned short l = *(unsigned short*)((char*)obj + 0xa);
    if (l > 0x7dc8) l = 0x7dc8;
    memcpy(buf, (char*)obj + 0xc, l);
    *plen = l;
    *(unsigned short*)((char*)obj + 0x7e90) = 0; /* builder [rbp+0x7ef0] header type word -> plain */
    log_msg("ENC437 plain body len=%u (inner=%u) type=0 buf=%p", (unsigned)l, (unsigned)inner, buf);
    return 1;
}
extern void my_Enc437_entry(void);
__asm__(
".text\n"
".globl my_Enc437_entry\n"
"my_Enc437_entry:\n"
"  subq $0x48, %rsp\n"
"  movq %rcx, 0x20(%rsp)\n"
"  movq %rdx, 0x28(%rsp)\n"
"  movq %r8,  0x30(%rsp)\n"
"  movq %r9,  0x38(%rsp)\n"
"  call my_Enc437_C\n"
"  testl %eax, %eax\n"
"  jne 1f\n"
"  movq 0x20(%rsp), %rcx\n"
"  movq 0x28(%rsp), %rdx\n"
"  movq 0x30(%rsp), %r8\n"
"  movq 0x38(%rsp), %r9\n"
"  addq $0x48, %rsp\n"
"  jmp *o_Encoder(%rip)\n"
"1:\n"
"  movl $0x1b5, %edi\n"
"  movl $1, %eax\n"
"  addq $0x48, %rsp\n"
"  ret\n"
);
static void try_hook_network(void) {
    static int done = 0;
    if (done) return;
    HMODULE net = GetModuleHandleW(L"Network.dll");
    if (!net) return;
    done = 1;
    void* target = (void*)((char*)net + 0x1f73c0);
    MH_STATUS c = MH_CreateHook(target, (void*)&my_NetDispatch, (void**)&o_NetDispatch);
    MH_STATUS e = (c == MH_OK) ? MH_EnableHook(target) : c;
    log_msg("=== NetDispatch hook net=%p target=%p create=%d enable=%d", net, target, (int)c, (int)e);
    void* itarget = (void*)((char*)net + 0x343c70);
    MH_STATUS c2 = MH_CreateHook(itarget, (void*)&my_InnerDispatch, (void**)&o_InnerDispatch);
    MH_STATUS e2 = (c2 == MH_OK) ? MH_EnableHook(itarget) : c2;
    log_msg("=== InnerDispatch hook net=%p target=%p create=%d enable=%d", net, itarget, (int)c2, (int)e2);
    void* dtarget = (void*)((char*)net + 0x3aed00);
    MH_STATUS c3 = MH_CreateHook(dtarget, (void*)&my_NetDeliver, (void**)&o_NetDeliver);
    MH_STATUS e3 = (c3 == MH_OK) ? MH_EnableHook(dtarget) : c3;
    log_msg("=== NetDeliver hook net=%p target=%p create=%d enable=%d", net, dtarget, (int)c3, (int)e3);
    void* ifdt = (void*)((char*)net + 0x3e34b0);
    MH_STATUS c4 = MH_CreateHook(ifdt, (void*)&my_IfaceDispatch, (void**)&o_IfaceDispatch);
    MH_STATUS e4 = (c4 == MH_OK) ? MH_EnableHook(ifdt) : c4;
    log_msg("=== IfaceDispatch hook net=%p target=%p create=%d enable=%d", net, ifdt, (int)c4, (int)e4);
    void* bct = (void*)((char*)net + 0x3d88c0);
    MH_STATUS c5 = MH_CreateHook(bct, (void*)&my_NetBroadcast, (void**)&o_NetBroadcast);
    MH_STATUS e5 = (c5 == MH_OK) ? MH_EnableHook(bct) : c5;
    log_msg("=== NetBroadcast hook net=%p target=%p create=%d enable=%d", net, bct, (int)c5, (int)e5);
    void* nt = (void*)((char*)net + 0x3b4670);
    MH_STATUS c6 = MH_CreateHook(nt, (void*)&my_NetTask, (void**)&o_NetTask);
    MH_STATUS e6 = (c6 == MH_OK) ? MH_EnableHook(nt) : c6;
    log_msg("=== NetTask hook net=%p target=%p create=%d enable=%d", net, nt, (int)c6, (int)e6);
    void* s8 = (void*)((char*)net + 0x3e2c10);
    MH_STATUS c7 = MH_CreateHook(s8, (void*)&my_NetSlot8, (void**)&o_NetSlot8);
    MH_STATUS e7 = (c7 == MH_OK) ? MH_EnableHook(s8) : c7;
    log_msg("=== NetSlot8 hook net=%p target=%p create=%d enable=%d", net, s8, (int)c7, (int)e7);
    void* ck = (void*)((char*)net + 0x3aca30);
    MH_STATUS c8 = MH_CreateHook(ck, (void*)&my_NetChk, (void**)&o_NetChk);
    MH_STATUS e8 = (c8 == MH_OK) ? MH_EnableHook(ck) : c8;
    log_msg("=== NetChk hook net=%p target=%p create=%d enable=%d", net, ck, (int)c8, (int)e8);
    void* dt = (void*)((char*)net + 0x3523c0);
    MH_STATUS c9 = MH_CreateHook(dt, (void*)&my_NetDecode, (void**)&o_NetDecode);
    MH_STATUS e9 = (c9 == MH_OK) ? MH_EnableHook(dt) : c9;
    log_msg("=== NetDecode hook net=%p target=%p create=%d enable=%d", net, dt, (int)c9, (int)e9);
    void* et = (void*)((char*)net + 0x331710);
    MH_STATUS c10 = MH_CreateHook(et, (void*)&my_NetExpand, (void**)&o_NetExpand);
    MH_STATUS e10 = (c10 == MH_OK) ? MH_EnableHook(et) : c10;
    log_msg("=== NetExpand hook net=%p target=%p create=%d enable=%d", net, et, (int)c10, (int)e10);
    unsigned char* cj = (unsigned char*)net + 0x344138;
    DWORD oldp2 = 0;
    if (VirtualProtect(cj, 2, PAGE_EXECUTE_READWRITE, &oldp2)) {
        log_msg("=== force expand patch at %p bytes=%02x %02x", cj, cj[0], cj[1]);
        cj[0] = 0x90; cj[1] = 0x90;
        VirtualProtect(cj, 2, oldp2, &oldp2);
        FlushInstructionCache(GetCurrentProcess(), cj, 2);
    }
    unsigned char* jn = (unsigned char*)net + 0x3b4ff2;
    DWORD oldp = 0;
    if (VirtualProtect(jn, 6, PAGE_EXECUTE_READWRITE, &oldp)) {
        memset(jn, 0x90, 6);
        VirtualProtect(jn, 6, oldp, &oldp);
        log_msg("=== patched checksum jne @%p to NOP", jn);
    }
    void* rgt = (void*)((char*)net + 0x3e4de0);
    MH_STATUS c11 = MH_CreateHook(rgt, (void*)&my_ReqGameSrv, (void**)&o_ReqGameSrv);
    MH_STATUS e11 = (c11 == MH_OK) ? MH_EnableHook(rgt) : c11;
    log_msg("=== ReqGameSrv hook net=%p target=%p create=%d enable=%d", net, rgt, (int)c11, (int)e11);
    void* gst = (void*)((char*)net + 0x3b5d10);
    MH_STATUS c12 = MH_CreateHook(gst, (void*)&my_GameSockSend, (void**)&o_GameSockSend);
    MH_STATUS e12 = (c12 == MH_OK) ? MH_EnableHook(gst) : c12;
    log_msg("=== GameSockSend hook net=%p target=%p create=%d enable=%d", net, gst, (int)c12, (int)e12);
    void* rst = (void*)((char*)net + 0x3c3460);
    MH_STATUS c13 = MH_CreateHook(rst, (void*)&my_NetRawSend, (void**)&o_NetRawSend);
    MH_STATUS e13 = (c13 == MH_OK) ? MH_EnableHook(rst) : c13;
    log_msg("=== RawSend hook net=%p target=%p create=%d enable=%d", net, rst, (int)c13, (int)e13);
    void* wst = (void*)((char*)net + 0x320630);
    MH_STATUS c14 = MH_CreateHook(wst, (void*)&my_WrapChk, (void**)&o_WrapChk);
    MH_STATUS e14 = (c14 == MH_OK) ? MH_EnableHook(wst) : c14;
    log_msg("=== WrapChk hook net=%p target=%p create=%d enable=%d", net, wst, (int)c14, (int)e14);
    void* est = (void*)((char*)net + 0x2ed140);
    MH_STATUS c15 = MH_CreateHook(est, (void*)&my_Enc437_entry, (void**)&o_Encoder);
    MH_STATUS e15 = (c15 == MH_OK) ? MH_EnableHook(est) : c15;
    log_msg("=== Enc437 hook net=%p target=%p create=%d enable=%d", net, est, (int)c15, (int)e15);
    void* d437 = (void*)((char*)net + 0xc8290);
    MH_STATUS c16 = MH_CreateHook(d437, (void*)&my_Dec437, (void**)&o_Dec437);
    MH_STATUS e16 = (c16 == MH_OK) ? MH_EnableHook(d437) : c16;
    log_msg("=== Dec437 hook net=%p target=%p create=%d enable=%d", net, d437, (int)c16, (int)e16);
}
static void __fastcall my_FrameUpdate(void* self) {
    LONG n = InterlockedIncrement(&g_frame_calls);
    static void* last_player = (void*)1;
    void* obj = NULL, *vt2 = NULL;
    if (n <= 5) dbglog("FUpd #%ld enter self=%p", n, self);
    void* player = probe_main_player(&obj, &vt2);
    if (n <= 5) dbglog("FUpd #%ld probed player=%p obj=%p", n, player, obj);
    if (player != last_player || n <= 5 || (n % 300) == 0) {
        last_player = player;
        HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
        void* g = tk ? *(void**)((char*)tk + 0x2134038) : NULL;
        log_msg("CALL CGameMain::FrameUpdate #%ld self=%p global=%p obj=%p vt2=%p mainplayer=%p", n, self, g, obj, vt2, player);
        {
            void* retp = __builtin_return_address(0);
            void* rnd = self ? *(void**)((char*)self + 0x18) : NULL;
            log_msg("  FRAME-DIAG #%ld ret=%p retoff=%llx b289=%u rnd=%p r170=%d r700=%u rde2=%u",
                    n, retp, tk ? (unsigned long long)((char*)retp - (char*)tk) : 0ULL,
                    self ? *((unsigned char*)self + 0x289) : 0, rnd,
                    rnd ? *(int*)((char*)rnd + 0x170) : -1,
                    rnd ? *((unsigned char*)rnd + 0x700) : 0,
                    rnd ? *(unsigned short*)((char*)rnd + 0xde2) : 0);
        }
    }
    if (n <= 5) dbglog("FrameUpdate #%ld calling orig", n);
    if (o_FrameUpdate) o_FrameUpdate(self);
    if (n <= 5) dbglog("FrameUpdate #%ld returned", n);
}
typedef void (__fastcall *RenderFrame_t)(void* self);
static RenderFrame_t o_RenderFrame = NULL;
static volatile LONG g_render_calls = 0;
static void maybe_open_startmenu(HMODULE tk);
static void __fastcall my_RenderFrame(void* self) {
    LONG n = InterlockedIncrement(&g_render_calls);
    HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
    void* retp = __builtin_return_address(0);
    void* rnd = self ? *(void**)((char*)self + 0x18) : NULL;
    if (n <= 8 || (n % 300) == 0) {
        log_msg("CALL CGameMain::RenderFrame #%ld self=%p ret=%p retoff=%llx b289=%u rnd=%p r170=%d r700=%u rde2=%u",
                n, self, retp, tk ? (unsigned long long)((char*)retp - (char*)tk) : 0ULL,
                self ? *((unsigned char*)self + 0x289) : 0, rnd,
                rnd ? *(int*)((char*)rnd + 0x170) : -1,
                rnd ? *((unsigned char*)rnd + 0x700) : 0,
                rnd ? *(unsigned short*)((char*)rnd + 0xde2) : 0);
    }
    if (n >= 120 && (n % 60) == 0) maybe_open_startmenu(tk);
    if (o_RenderFrame) o_RenderFrame(self);
    if (n <= 8) {
        log_msg("RET  CGameMain::RenderFrame #%ld rnd=%p r170=%d r700=%u",
                n, rnd, rnd ? *(int*)((char*)rnd + 0x170) : -1,
                rnd ? *((unsigned char*)rnd + 0x700) : 0);
    }
}

/* ---- scene/render-target gate diagnostics (v23) ---- */
typedef void (__fastcall *GateOuter_t)(void* self);
static GateOuter_t o_GateOuter = NULL;
static volatile LONG g_gate_outer_calls = 0;
static volatile LONG g_gate_flag_sets = 0;
static volatile LONG g_gate_flag_clears = 0;
static void __fastcall my_GateOuter(void* self) {
    LONG n = InterlockedIncrement(&g_gate_outer_calls);
    void* rnd = self ? *(void**)((char*)self + 0x18) : NULL;
    int s0 = rnd ? *(int*)((char*)rnd + 0x170) : -1;
    unsigned int f0 = rnd ? *((unsigned char*)rnd + 0x178) : 0;
    int show = (n <= 8 || (n % 600) == 0);
    if (show) {
        log_msg("GATE-OUTER #%ld enter self=%p rnd=%p state=%d flag178=%u r700=%u a30=%p a38=%p a40=%p cnt10c=%d",
                n, self, rnd, s0, f0,
                rnd ? *((unsigned char*)rnd + 0x700) : 0,
                rnd ? *(void**)((char*)rnd + 0xa30) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa38) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa40) : NULL,
                rnd ? *(int*)((char*)rnd + 0x10c) : -1);
    }
    if (o_GateOuter) o_GateOuter(self);
    int s1 = rnd ? *(int*)((char*)rnd + 0x170) : -1;
    unsigned int f1 = rnd ? *((unsigned char*)rnd + 0x178) : 0;
    LONG sets = 0, clears = 0;
    if (!f0 && f1) sets = InterlockedIncrement(&g_gate_flag_sets);
    if (f0 && !f1) clears = InterlockedIncrement(&g_gate_flag_clears);
    if (show || (sets && sets <= 12) || (clears && clears <= 12)) {
        log_msg("GATE-OUTER #%ld return self=%p rnd=%p state=%d flag178=%u sets=%ld clears=%ld a38=%p a40=%p a48=%p",
                n, self, rnd, s1, f1, sets, clears,
                rnd ? *(void**)((char*)rnd + 0xa38) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa40) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa48) : NULL);
    }
}

typedef unsigned char (__fastcall *RtgSwitch_t)(void* rnd, void* group, unsigned int mode);
static RtgSwitch_t o_RtgSwitch = NULL;
static volatile LONG g_rtg_calls = 0;
static volatile LONG g_rtg_true = 0;
static volatile LONG g_rtg_false = 0;
static unsigned char __fastcall my_RtgSwitch(void* rnd, void* group, unsigned int mode) {
    LONG n = InterlockedIncrement(&g_rtg_calls);
    int s0 = rnd ? *(int*)((char*)rnd + 0x170) : -1;
    unsigned int f0 = rnd ? *((unsigned char*)rnd + 0x178) : 0;
    int show = (n <= 12 || (n % 120) == 0);
    if (show) {
        log_msg("RTG-SWITCH #%ld enter rnd=%p group=%p mode=%u state=%d flag178=%u r700=%u a30=%p a38=%p a40=%p cnt10c=%d",
                n, rnd, group, mode, s0, f0,
                rnd ? *((unsigned char*)rnd + 0x700) : 0,
                rnd ? *(void**)((char*)rnd + 0xa30) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa38) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa40) : NULL,
                rnd ? *(int*)((char*)rnd + 0x10c) : -1);
    }
    unsigned char r = o_RtgSwitch ? o_RtgSwitch(rnd, group, mode) : 0;
    LONG tc = r ? InterlockedIncrement(&g_rtg_true) : InterlockedIncrement(&g_rtg_false);
    if (show || (r && tc <= 12) || (!r && tc <= 12)) {
        log_msg("RTG-SWITCH #%ld ret=%u ok=%ld fail=%ld rnd=%p state=%d flag178=%u r700=%u a30=%p a38=%p a40=%p cnt10c=%d",
                n, (unsigned int)r, g_rtg_true, g_rtg_false, rnd,
                rnd ? *(int*)((char*)rnd + 0x170) : -1,
                rnd ? *((unsigned char*)rnd + 0x178) : 0,
                rnd ? *((unsigned char*)rnd + 0x700) : 0,
                rnd ? *(void**)((char*)rnd + 0xa30) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa38) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa40) : NULL,
                rnd ? *(int*)((char*)rnd + 0x10c) : -1);
    }
    return r;
}

typedef void (__fastcall *RtgCommit_t)(void* rnd, void* arg, unsigned int mode);
static RtgCommit_t o_RtgCommit = NULL;
static volatile LONG g_rtg_commit_calls = 0;
static void __fastcall my_RtgCommit(void* rnd, void* arg, unsigned int mode) {
    LONG n = InterlockedIncrement(&g_rtg_commit_calls);
    if (n <= 12 || (n % 300) == 0) {
        log_msg("RTG-COMMIT #%ld enter rnd=%p arg=%p mode=%u state=%d flag178=%u r700=%u a30=%p a38=%p a40=%p",
                n, rnd, arg, mode,
                rnd ? *(int*)((char*)rnd + 0x170) : -1,
                rnd ? *((unsigned char*)rnd + 0x178) : 0,
                rnd ? *((unsigned char*)rnd + 0x700) : 0,
                rnd ? *(void**)((char*)rnd + 0xa30) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa38) : NULL,
                rnd ? *(void**)((char*)rnd + 0xa40) : NULL);
    }
    if (o_RtgCommit) o_RtgCommit(rnd, arg, mode);
}

static long long __fastcall my_TopKartOnMessage(void* self, void* hwnd, unsigned int msg, unsigned long long wp, void* lp) {
    LONG n = InterlockedIncrement(&g_tkmsg_calls);
    void* cgm = self ? *(void**)((char*)self + 0x18) : NULL;
    if ((msg == 0x113 && wp == 0x114514 && n <= 8) || (msg != 0x113 && n <= 40) || (n % 500) == 0) {
        log_msg("CALL CTopKart::OnMessage #%ld self=%p hwnd=%p msg=%x wp=%llx lp=%p cgm=%p t90=%llx t98=%llx ta8=%x",
                n, self, hwnd, msg, wp, lp, cgm,
                cgm ? *(unsigned long long*)((char*)cgm + 0x90) : 0ULL,
                cgm ? *(unsigned long long*)((char*)cgm + 0x98) : 0ULL,
                cgm ? *(unsigned int*)((char*)cgm + 0xa8) : 0U);
    }
    dbglog("TKMsg #%ld msg=%x wp=%llx enter", n, msg, wp);
    long long r = o_TopKartOnMessage ? o_TopKartOnMessage(self, hwnd, msg, wp, lp) : 0;
    if (n <= 80 || msg == 0x113) dbglog("TKMsg #%ld msg=%x ret=%lld", n, msg, r);
    if (msg == 0x113 && wp == 0x114514 && n <= 8) {
        log_msg("RET  CTopKart::OnMessage #%ld r=%lld t90=%llx t98=%llx ta8=%x", n, r,
                cgm ? *(unsigned long long*)((char*)cgm + 0x90) : 0ULL,
                cgm ? *(unsigned long long*)((char*)cgm + 0x98) : 0ULL,
                cgm ? *(unsigned int*)((char*)cgm + 0xa8) : 0U);
    }
    return r;
}
static long long __fastcall my_CGameMainMsg(void* self, void* hwnd, unsigned int msg, unsigned long long wp, void* lp) {
    LONG n = InterlockedIncrement(&g_cgmsg_calls);
    int mi = (msg >= 0x200 && msg <= 0x20d);
    dbglog("CGMsg #%ld msg=%x wp=%llx lp=%p", n, msg, wp, lp);
    if (n <= 60 || (n % 500) == 0 || mi) {
        log_msg("CALL CGameMain::Msg #%ld self=%p hwnd=%p msg=%x wp=%llx lp=%p xy=%d,%d", n, self, hwnd, msg, wp, lp, (int)(short)((uintptr_t)lp & 0xffff), (int)(short)(((uintptr_t)lp >> 16) & 0xffff));
    }
    long long r = o_CGameMainMsg ? o_CGameMainMsg(self, hwnd, msg, wp, lp) : 0;
    if (mi) log_msg("RET  CGameMain::Msg #%ld msg=%x r=%lld", n, msg, (long long)r);
    return (long long)r;
}
typedef int (__fastcall *WndProcMgr_t)(void*, void*, unsigned int, unsigned long long, void*);
static WndProcMgr_t o_WndProcMgr = NULL;
static volatile LONG g_wmgr_calls = 0;
static int __fastcall my_WndProcMgr(void* self, void* hwnd, unsigned int msg, unsigned long long wp, void* lp) {
    LONG n = InterlockedIncrement(&g_wmgr_calls);
    int mi = (msg >= 0x200 && msg <= 0x20d);
    if (mi) log_msg("WMGR-IN #%ld self=%p hwnd=%p msg=%x wp=%llx lp=%p xy=%d,%d", n, self, hwnd, msg, wp, lp, (int)(short)((uintptr_t)lp & 0xffff), (int)(short)(((uintptr_t)lp >> 16) & 0xffff));
    int r = o_WndProcMgr ? o_WndProcMgr(self, hwnd, msg, wp, lp) : 0;
    if (mi) log_msg("WMGR-OUT #%ld msg=%x ret=%d", n, msg, r);
    return r;
}

typedef int (__fastcall *LuaBufLoad_t)(void* L, const unsigned char* buf, unsigned int len, const char* name);
static LuaBufLoad_t o_LuaBufLoad = NULL;
static volatile LONG g_lua_load_calls = 0;
typedef int (__fastcall *LuaDoFile_t)(void* L, const char* filename);
static LuaDoFile_t o_LuaDoFile = NULL;
static volatile LONG g_lua_file_calls = 0;
static __thread int t_in_load = 0;
static __thread int t_in_bufload = 0;
static volatile LONG g_lobby_arm = 0;
static volatile LONG g_lobby_injected = 0;

static const char* lua_base_name(const char* p) {
    if (!p) return "null";
    const char* a = strrchr(p, '\\');
    const char* b = strrchr(p, '/');
    const char* q = a > b ? a : b;
    return q ? q + 1 : p;
}

static void dump_lua_buffer(LONG n, const unsigned char* buf, unsigned int len, const char* name) {
    if (!buf || !len || len > 4u * 1024u * 1024u) return;
    CreateDirectoryA("C:\\Users\\owen\\Desktop\\lua_dump", NULL);
    char base[120];
    const char* src = lua_base_name(name);
    int j = 0;
    for (int i = 0; src[i] && j < (int)sizeof(base) - 1; i++) {
        unsigned char c = (unsigned char)src[i];
        base[j++] = ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                     (c >= '0' && c <= '9') || c == '.' || c == '-' || c == '_') ? (char)c : '_';
    }
    if (j == 0) { base[0] = 'x'; base[1] = 0; j = 1; }
    base[j] = 0;
    char path[360];
    snprintf(path, sizeof(path), "C:\\Users\\owen\\Desktop\\lua_dump\\L%04ld_%s", n, base);
    HANDLE h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD w = 0;
        WriteFile(h, buf, len, &w, NULL);
        CloseHandle(h);
    }
}


/* v56b: deferred .lua source dump (copied on Lua thread, written by worker thread to avoid timing shift) */
#define LUA_DEFER_MAX 1024
static unsigned char* g_lua_defer_buf[LUA_DEFER_MAX];
static unsigned int   g_lua_defer_len[LUA_DEFER_MAX];
static char           g_lua_defer_name[LUA_DEFER_MAX][160];
static volatile LONG  g_lua_defer_state[LUA_DEFER_MAX];
static volatile LONG  g_lua_defer_cnt = 0;
static void defer_lua_buffer(LONG n, const unsigned char* buf, unsigned int len, const char* name) {
    LONG idx = InterlockedIncrement(&g_lua_defer_cnt) - 1;
    if (idx < 0 || idx >= LUA_DEFER_MAX) return;
    if (!buf || !len || len > 1024u * 1024u) { InterlockedExchange(&g_lua_defer_state[idx], 2); return; }
    unsigned char* p = (unsigned char*)malloc(len);
    if (!p) { InterlockedExchange(&g_lua_defer_state[idx], 2); return; }
    memcpy(p, buf, len);
    g_lua_defer_buf[idx] = p;
    g_lua_defer_len[idx] = len;
    const char* src = lua_base_name(name);
    int j = snprintf(g_lua_defer_name[idx], sizeof(g_lua_defer_name[idx]), "LUA%05ld_", (long)n);
    for (int i = 0; src[i] && j < 150; i++) {
        unsigned char c = (unsigned char)src[i];
        g_lua_defer_name[idx][j++] = ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                     (c >= '0' && c <= '9') || c == '.' || c == '-' || c == '_') ? (char)c : '_';
    }
    g_lua_defer_name[idx][j] = 0;
    InterlockedExchange(&g_lua_defer_state[idx], 1);
}
static void flush_lua_defer(void) {
    LONG cnt = g_lua_defer_cnt; if (cnt > LUA_DEFER_MAX) cnt = LUA_DEFER_MAX;
    for (LONG i = 0; i < cnt; i++) {
        if (InterlockedCompareExchange(&g_lua_defer_state[i], 2, 1) != 1) continue;
        unsigned char* p = g_lua_defer_buf[i]; unsigned int len = g_lua_defer_len[i]; const char* nm = g_lua_defer_name[i];
        if (p && len && nm[0]) {
            CreateDirectoryA("C:\\Users\\owen\\Desktop\\lua_dump", NULL);
            char path[360];
            snprintf(path, sizeof(path), "C:\\Users\\owen\\Desktop\\lua_dump\\LUA_%s", nm);
            HANDLE h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
            if (h != INVALID_HANDLE_VALUE) { DWORD w = 0; WriteFile(h, p, len, &w, NULL); CloseHandle(h); }
        }
        if (p) free(p);
        g_lua_defer_buf[i] = NULL; g_lua_defer_len[i] = 0;
    }
}
static volatile LONG g_lobby_injected1 = 0;
static volatile LONG g_lobby_injected2 = 0;
__attribute__((noinline)) static const unsigned char* lobby_patch_buf(const unsigned char* buf, unsigned int* plen, const char* fn) {
    if (!g_lobby_arm || !fn) return buf;
    if (strstr(fn, "CRequestC2SGetTimesExperienceInfoPara.luc") && InterlockedCompareExchange(&g_lobby_injected1, 1, 0) == 0) {
        log_msg("LOBBY-INJECT1 replacing %s len=%u with phase1 len=%u", fn, *plen, g_lobby_payload1_len);
        *plen = g_lobby_payload1_len;
        return g_lobby_payload1;
    }
    if (strstr(fn, "Model_LobbyUI.luc") && InterlockedCompareExchange(&g_lobby_injected2, 1, 0) == 0) {
        log_msg("LOBBY-INJECT2 replacing %s len=%u with phase2 len=%u", fn, *plen, g_lobby_payload2_len);
        *plen = g_lobby_payload2_len;
        return g_lobby_payload2;
    }
    return buf;
}
static int __fastcall my_LuaBufLoad(void* L, const unsigned char* buf, unsigned int len, const char* name) {
    LONG n = InterlockedIncrement(&g_lua_load_calls);
    const char* fn = (t_in_load > 0) ? name : NULL;
    if (fn && strstr(fn, ".luc")) {
        log_msg("LUA-LOAD #%ld L=%p buf=%p len=%u name=%s", n, L, buf, len, fn);
        if (n <= 1400) dump_lua_buffer(n, buf, len, fn);
    } else if (fn) {
        defer_lua_buffer(n, buf, len, fn);
    } else {
        if (n <= 60) log_msg("LUA-RAW  #%ld L=%p buf=%p len=%u", n, L, buf, len);
        defer_lua_buffer(n, buf, len, "RAW");
    }
    buf = lobby_patch_buf(buf, &len, fn);
    t_in_bufload++;
    int lr = o_LuaBufLoad ? o_LuaBufLoad(L, buf, len, name) : -1;
    t_in_bufload--;
    return lr;
}

/* v57: hook lua_load (tk+0x1891050) to capture chunks compiled from Lua source strings (load("...","dostring")) */
typedef const char* (__fastcall *LuaReader_t)(void* L, void* ud, size_t* sz);
typedef int (__fastcall *LuaLoad_t)(void* L, LuaReader_t reader, void* data, const char* chunkname, const char* mode);
static LuaLoad_t o_LuaLoad = NULL;
static volatile LONG g_lua_load2_calls = 0;
static __thread LuaReader_t t_r_reader = NULL;
static __thread void* t_r_data = NULL;
static __thread unsigned char* t_r_buf = NULL;
static __thread size_t t_r_len = 0, t_r_cap = 0;
static const char* __fastcall my_lua_reader(void* L, void* ud, size_t* sz) {
    const char* p = t_r_reader ? t_r_reader(L, t_r_data, sz) : NULL;
    if (p && sz) {
        size_t nn = *sz;
        if (nn > 0 && t_r_len + nn <= 512u * 1024u) {
            if (t_r_len + nn > t_r_cap) {
                size_t nc = (t_r_len + nn) * 2 + 4096;
                if (nc > 1024u * 1024u) nc = 1024u * 1024u;
                unsigned char* nb = (unsigned char*)realloc(t_r_buf, nc);
                if (nb) { t_r_buf = nb; t_r_cap = nc; }
            }
            if (t_r_len + nn <= t_r_cap) { memcpy(t_r_buf + t_r_len, p, nn); t_r_len += nn; }
        }
    }
    return p;
}
static int __fastcall my_LuaLoad(void* L, LuaReader_t reader, void* data, const char* chunkname, const char* mode) {
    if (t_in_bufload > 0) {
        /* already captured by my_LuaBufLoad; forward untouched */
        return o_LuaLoad ? o_LuaLoad(L, reader, data, chunkname, mode) : -1;
    }
    LONG n = InterlockedIncrement(&g_lua_load2_calls);
    t_r_reader = reader; t_r_data = data; t_r_len = 0;
    int r = o_LuaLoad ? o_LuaLoad(L, my_lua_reader, NULL, chunkname, mode) : -1;
    if (n <= 20) log_msg("LUA-LOAD2CALL #%ld name=%s ret=%d len=%u", n, chunkname ? chunkname : "(null)", r, (unsigned)t_r_len);
    if (r == 0 && t_r_len > 0 && t_r_buf) {
        char nm[128];
        const char* cn = chunkname ? chunkname : "null";
        snprintf(nm, sizeof(nm), "LOAD_%s", lua_base_name(cn));
        if (n <= 60 || (n % 100) == 0) log_msg("LUA-LOAD2 #%ld name=%s len=%u ret=%d", n, cn, (unsigned)t_r_len, r);
        defer_lua_buffer(200000 + n, t_r_buf, (unsigned)t_r_len, nm);
    }
    t_r_reader = NULL; t_r_data = NULL; t_r_len = 0;
    return r;
}

static int __fastcall my_LuaDoFile(void* a, const char* b) {
    LONG n = InterlockedIncrement(&g_lua_file_calls);
    if (n <= 4 || (n % 500) == 0) log_msg("LUA-FILE #%ld a=%p b=%p", n, a, b);
    t_in_load++;
    int r = o_LuaDoFile ? o_LuaDoFile(a, b) : -1;
    t_in_load--;
    return r;
}

typedef void* (__fastcall *GotoScreen_t)(void* root, const char* name);
static GotoScreen_t o_GotoScreen = NULL;
static volatile LONG g_goto_screen_calls = 0;
static void* __fastcall my_GotoScreen(void* root, const char* name) {
    LONG n = InterlockedIncrement(&g_goto_screen_calls);
    log_msg("GOTO-SCREEN #%ld root=%p name=%s", n, root, name ? name : "(null)");
    void* r = o_GotoScreen ? o_GotoScreen(root, name) : NULL;
    log_msg("GOTO-SCREEN #%ld ret=%p", n, r);
    return r;
}

static volatile LONG g_startmenu_attempts = 0;
static void maybe_open_startmenu(HMODULE tk) {
    if (!o_GotoScreen || !tk) return;
    void* root = *(void**)((char*)tk + 0x2171380);
    if (!root || *(void**)((char*)root + 0xa60)) return;
    LONG a = InterlockedIncrement(&g_startmenu_attempts);
    if (a > 10) return;
    log_msg("STARTMENU-TRY #%ld root=%p", a, root);
    void* r = o_GotoScreen(root, "startmenu");
    void* cur = *(void**)((char*)root + 0xa60);
    if (cur) g_lobby_arm = 1;
    log_msg("STARTMENU-TRY #%ld ret=%p cur=%p arm=%ld", a, r, cur, g_lobby_arm);
}

typedef int (__fastcall *ui_gate_fn)(void*);
static ui_gate_fn o_UiGate;
static volatile LONG g_uigate_n;
/* bounded, race-tolerant "have I seen this pointer" set (no writes past seen[2047]) */
static int seen_add(void** seen, volatile LONG* nseen, void* self) {
    LONG ns = *nseen;
    if (ns < 0) ns = 0;
    if (ns > 2048) ns = 2048;
    for (LONG i = 0; i < ns; i++) if (seen[i] == self) return 0;
    if (ns >= 2048) return 0;
    LONG idx = InterlockedIncrement(nseen) - 1;
    if (idx >= 0 && idx < 2048) { seen[idx] = self; return 1; }
    InterlockedDecrement(nseen);
    return 0;
}
static int __fastcall my_UiGate(void* self) {
    int r = o_UiGate ? o_UiGate(self) : 0;
    LONG n = InterlockedIncrement(&g_uigate_n);
    static void* seen[2048]; static volatile LONG nseen;
    int isnew = 0;
    if (self) {
        isnew = seen_add(seen, &nseen, self);
    }
    if (self && (isnew || n == 1 || (n % 10000) == 0)) {
        uintptr_t tb = (uintptr_t)GetModuleHandleW(L"Top-Kart.dll");
        uintptr_t vt = *(uintptr_t*)self;
        DWORD fl = *(DWORD*)((char*)self + 0x5f0);
        void* par = *(void**)((char*)self + 0x30);
        log_msg("UIGATE%s #%ld self=%p vtRVA=%llx flags=%lx parent=%p ret=%d", isnew?"-NEW":"", n, self,
                (unsigned long long)(vt - tb), (unsigned long)fl, par, r);
    }
    return r;
}

typedef void (__fastcall *ui_draw_fn)(void*);
static ui_draw_fn o_UiDrawBase, o_UiDrawCtrl, o_UiDrawLabel;
static volatile LONG g_uidraw_base_n, g_uidraw_ctrl_n, g_uidraw_label_n;
static void log_ui_draw(const char* kind, void* self, long n, void** seen, volatile LONG* nseen) {
    int isnew = 0;
    if (self) {
        isnew = seen_add(seen, nseen, self);
    }
    if (self && (isnew || n <= 3 || (n % 3000) == 0)) {
        uintptr_t tb = (uintptr_t)GetModuleHandleW(L"Top-Kart.dll");
        uintptr_t vt = *(uintptr_t*)self;
        DWORD fl = *(DWORD*)((char*)self + 0x5f0);
        DWORD f7 = *(DWORD*)((char*)self + 0x770);
        void* par = *(void**)((char*)self + 0x30);
        void* p318 = *(void**)((char*)self + 0x318);
        int b844 = *(unsigned char*)((char*)self + 0x844);
        log_msg("UIDRAW-%s%s #%ld self=%p vtRVA=%llx fl=%lx f770=%lx par=%p p318=%p b844=%d", kind,
                isnew ? "-NEW" : "", n, self, (unsigned long long)(vt - tb),
                (unsigned long)fl, (unsigned long)f7, par, p318, b844);
    }
}
static void __fastcall my_UiDrawBase(void* self) {
    LONG n = InterlockedIncrement(&g_uidraw_base_n);
    static void* seen[2048]; static volatile LONG nseen;
    log_ui_draw("BASE", self, n, seen, &nseen);
    void* pic = *(void**)((char*)self + 0x2d8);
    void* core = pic ? *(void**)((char*)pic + 0x10) : 0;
    int st0 = -1, st1 = -1;
    if (core) st0 = *(int*)((char*)core + 0x78);
    if (o_UiDrawBase) o_UiDrawBase(self); else nseen = -1;
    if (pic) {
        if (core) st1 = *(int*)((char*)core + 0x78);
        static volatile LONG nlog;
        if (InterlockedIncrement(&nlog) <= 16)
            log_msg("UIDRAW-STATE n=%ld self=%p pic=%p core=%p st=%d->%d", n, self, pic, core, st0, st1);
    }
}
static void __fastcall my_UiDrawCtrl(void* self) {
    LONG n = InterlockedIncrement(&g_uidraw_ctrl_n);
    static void* seen[2048]; static volatile LONG nseen;
    log_ui_draw("CTRL", self, n, seen, &nseen);
    if (o_UiDrawCtrl) o_UiDrawCtrl(self);
}
static void __fastcall my_UiDrawLabel(void* self) {
    LONG n = InterlockedIncrement(&g_uidraw_label_n);
    static void* seen[2048]; static volatile LONG nseen;
    log_ui_draw("LABEL", self, n, seen, &nseen);
    if (o_UiDrawLabel) o_UiDrawLabel(self);
}
typedef int (__fastcall *ui_evt_fn)(void*, unsigned int, unsigned int, unsigned int);
static ui_evt_fn o_UiEvt;
static volatile LONG g_uievt_n;
static int __fastcall my_UiEvt(void* self, unsigned int ev, unsigned int a3, unsigned int a4) {
    LONG n = InterlockedIncrement(&g_uievt_n);
    if (n <= 200 || (n % 1000) == 0) {
        uintptr_t tb = (uintptr_t)GetModuleHandleW(L"Top-Kart.dll");
        uintptr_t vt = self ? *(uintptr_t*)self : 0;
        log_msg("UIEVT-IN #%ld self=%p vtRVA=%llx ev=%u a3=%u a4=%u", n, self,
                (unsigned long long)(vt - tb), ev, a3, a4);
    }
    int r = o_UiEvt ? o_UiEvt(self, ev, a3, a4) : 0;
    if (n <= 200 || (n % 1000) == 0) log_msg("UIEVT-OUT #%ld ev=%u r=%d", n, ev, r);
    return r;
}

typedef int (__fastcall *cgui_msg_fn)(void*, void*, unsigned int, unsigned long long, long long);
static cgui_msg_fn o_CGuiMsg;
static volatile LONG g_cguimsg_n;
static int __fastcall my_CGuiMsg(void* self, void* hwnd, unsigned int msg, unsigned long long wp, long long lp) {
    LONG n = InterlockedIncrement(&g_cguimsg_n);
    volatile unsigned char* pf = (volatile unsigned char*)((char*)self + 0x91);
    unsigned char oldf = *pf;
    int mlog = (g_lobby_arm && msg != 0x113 && msg >= 0x100);
    if (mlog) {
        if (msg >= 0x200 && msg <= 0x209 && !*pf) *pf = 1;
        char bt[160]; bt[0] = 0;
        RtlCaptureStackBackTrace(1, 12, (PVOID*)bt, NULL);
        log_msg("CGUIMSG-IN #%ld self=%p hwnd=%p msg=%x wp=%llx lp=%llx f91=%u->%u", n, self, hwnd, msg, wp, lp, oldf, *pf);
        log_msg("CGUIMSG-STACK #%ld", n);
        void* f[12]; USHORT nf=RtlCaptureStackBackTrace(1,12,f,NULL);
        for(USHORT k=0;k<nf;k++){char a[96];fmt_addr(f[k],a,sizeof a);log_msg("  CGUIMSG %u %s",(unsigned)k,a);}
    }
    int r = o_CGuiMsg ? o_CGuiMsg(self, hwnd, msg, wp, lp) : 0;
    if (mlog) log_msg("CGUIMSG-OUT #%ld msg=%x r=%d f91=%u", n, msg, r, *pf);
    return r;
}

typedef int (__fastcall *ui_disp_fn)(void*, unsigned int, unsigned long long, unsigned long long);
static ui_disp_fn o_UiDisp;
static volatile LONG g_uidisp_n;
static int __fastcall my_UiDisp(void* root, unsigned int msg, unsigned long long wp, unsigned long long lp) {
    LONG n = InterlockedIncrement(&g_uidisp_n);
    if (n <= 300 || msg == 0x201 || msg == 0x202) log_msg("UIDISP-IN #%ld root=%p msg=%x wp=%llx lp=%llx", n, root, msg, wp, lp);
    int r = o_UiDisp ? o_UiDisp(root, msg, wp, lp) : 0;
    if (n <= 300 || msg == 0x201 || msg == 0x202) log_msg("UIDISP-OUT #%ld msg=%x r=%d", n, msg, r);
    return r;
}

static int tkhook_ok = 0;
static void try_hook_cgamemain(void) {
    if (tkhook_ok) return;
    HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
    if (!tk || tkhook_ok) return;
    void* target = (void*)((char*)tk + 0x49e4d0);
    MH_STATUS c = MH_CreateHook(target, (void*)&my_FrameUpdate, (void**)&o_FrameUpdate);
    MH_STATUS e = (c == MH_OK) ? MH_EnableHook(target) : c;
    if (c == MH_OK && e == MH_OK) tkhook_ok = 1;
    void* g = *(void**)((char*)tk + 0x2134038);
    log_msg("=== CGameMain::FrameUpdate hook tk=%p target=%p create=%d enable=%d global=%p", tk, target, (int)c, (int)e, g);
    void* rftarget = (void*)((char*)tk + 0x49d240);
    MH_STATUS cr = MH_CreateHook(rftarget, (void*)&my_RenderFrame, (void**)&o_RenderFrame);
    MH_STATUS er = (cr == MH_OK) ? MH_EnableHook(rftarget) : cr;
    log_msg("=== CGameMain::RenderFrame hook target=%p create=%d enable=%d", rftarget, (int)cr, (int)er);
    void* tkm = (void*)((char*)tk + 0x11e1f20);
    MH_STATUS c2 = MH_CreateHook(tkm, (void*)&my_TopKartOnMessage, (void**)&o_TopKartOnMessage);
    MH_STATUS e2 = (c2 == MH_OK) ? MH_EnableHook(tkm) : c2;
    log_msg("=== CTopKart::OnMessage hook tk=%p target=%p create=%d enable=%d", tk, tkm, (int)c2, (int)e2);
    void* cgm = (void*)((char*)tk + 0x4a8060);
    MH_STATUS c3 = MH_CreateHook(cgm, (void*)&my_CGameMainMsg, (void**)&o_CGameMainMsg);
    MH_STATUS e3 = (c3 == MH_OK) ? MH_EnableHook(cgm) : c3;
    log_msg("=== CGameMain::Msg hook tk=%p target=%p create=%d enable=%d", tk, cgm, (int)c3, (int)e3);
    void* wmgr = (void*)((char*)tk + 0x4b0af0);
    MH_STATUS cwm = MH_CreateHook(wmgr, (void*)&my_WndProcMgr, (void**)&o_WndProcMgr);
    MH_STATUS ewm = (cwm == MH_OK) ? MH_EnableHook(wmgr) : cwm;
    log_msg("=== CWndProcManager::OnMessage hook tk=%p target=%p create=%d enable=%d", tk, wmgr, (int)cwm, (int)ewm);
    void* rtarget = (void*)((char*)tk + 0x73e210);
    MH_STATUS c4 = MH_CreateHook(rtarget, (void*)&my_TkRecv, (void**)&o_TkRecv);
    MH_STATUS e4 = (c4 == MH_OK) ? MH_EnableHook(rtarget) : c4;
    log_msg("=== TK OnRecvMain hook tk=%p target=%p create=%d enable=%d", tk, rtarget, (int)c4, (int)e4);
    void* h100 = (void*)((char*)tk + 0x751140);
    MH_STATUS c5 = MH_CreateHook(h100, (void*)&my_TkMsg100, (void**)&o_TkMsg100);
    MH_STATUS e5 = (c5 == MH_OK) ? MH_EnableHook(h100) : c5;
    log_msg("=== TK Handler100 hook tk=%p target=%p create=%d enable=%d", tk, h100, (int)c5, (int)e5);
    void* h437 = (void*)((char*)tk + 0x759250);
    MH_STATUS c437 = MH_CreateHook(h437, (void*)&my_Tk437, (void**)&o_Tk437);
    MH_STATUS e437 = (c437 == MH_OK) ? MH_EnableHook(h437) : c437;
    log_msg("=== TK Handler437 hook tk=%p target=%p create=%d enable=%d", tk, h437, (int)c437, (int)e437);
    void* nxc = (void*)((char*)tk + 0x8c3640);
    MH_STATUS c6 = MH_CreateHook(nxc, (void*)&my_NxCreate, (void**)&o_NxCreate);
    MH_STATUS e6 = (c6 == MH_OK) ? MH_EnableHook(nxc) : c6;
    log_msg("=== NxPlayerMgr create hook tk=%p target=%p create=%d enable=%d", tk, nxc, (int)c6, (int)e6);
    void* lua = (void*)((char*)tk + 0x7467a0);
    MH_STATUS c7 = MH_CreateHook(lua, (void*)&my_LuaBridge, (void**)&o_LuaBridge);
    MH_STATUS e7 = (c7 == MH_OK) ? MH_EnableHook(lua) : c7;
    log_msg("=== Lua notify bridge hook tk=%p target=%p create=%d enable=%d", tk, lua, (int)c7, (int)e7);
    void* co = (void*)((char*)tk + 0x497120);
    MH_STATUS c8 = MH_CreateHook(co, (void*)&my_CreateOther, (void**)&o_CreateOther);
    MH_STATUS e8 = (c8 == MH_OK) ? MH_EnableHook(co) : c8;
    log_msg("=== CreateOtherModule hook tk=%p target=%p create=%d enable=%d", tk, co, (int)c8, (int)e8);

    void* gate = (void*)((char*)tk + 0x1365b80);
    MH_STATUS cg = MH_CreateHook(gate, (void*)&my_GateOuter, (void**)&o_GateOuter);
    MH_STATUS eg = (cg == MH_OK) ? MH_EnableHook(gate) : cg;
    log_msg("=== GateOuter 1365b80 hook tk=%p target=%p create=%d enable=%d", tk, gate, (int)cg, (int)eg);
    void* rtg = (void*)((char*)tk + 0x183ce20);
    MH_STATUS crtg = MH_CreateHook(rtg, (void*)&my_RtgSwitch, (void**)&o_RtgSwitch);
    MH_STATUS ertg = (crtg == MH_OK) ? MH_EnableHook(rtg) : crtg;
    log_msg("=== RtgSwitch 183ce20 hook tk=%p target=%p create=%d enable=%d", tk, rtg, (int)crtg, (int)ertg);
    void* rcommit = (void*)((char*)tk + 0x183d770);
    MH_STATUS crc = MH_CreateHook(rcommit, (void*)&my_RtgCommit, (void**)&o_RtgCommit);
    MH_STATUS erc = (crc == MH_OK) ? MH_EnableHook(rcommit) : crc;
    log_msg("=== RtgCommit 183d770 hook tk=%p target=%p create=%d enable=%d", tk, rcommit, (int)crc, (int)erc);

    void* luabuf = (void*)((char*)tk + 0xdbcec0);
    MH_STATUS clb = MH_CreateHook(luabuf, (void*)&my_LuaBufLoad, (void**)&o_LuaBufLoad);
    MH_STATUS elb = (clb == MH_OK) ? MH_EnableHook(luabuf) : clb;
    log_msg("=== LuaBufLoad dbcec0 hook tk=%p target=%p create=%d enable=%d", tk, luabuf, (int)clb, (int)elb);
    void* luado = (void*)((char*)tk + 0xdbd540);
    MH_STATUS cld = MH_CreateHook(luado, (void*)&my_LuaDoFile, (void**)&o_LuaDoFile);
    MH_STATUS eld = (cld == MH_OK) ? MH_EnableHook(luado) : cld;
    log_msg("=== LuaDoFile dbd540 hook tk=%p target=%p create=%d enable=%d", tk, luado, (int)cld, (int)eld);
    void* luaload = (void*)((char*)tk + 0x188ea70);
    MH_STATUS cll = MH_CreateHook(luaload, (void*)&my_LuaLoad, (void**)&o_LuaLoad);
    MH_STATUS ell = (cll == MH_OK) ? MH_EnableHook(luaload) : cll;
    log_msg("=== LuaLoad 188ea70 hook tk=%p target=%p create=%d enable=%d", tk, luaload, (int)cll, (int)ell);
    void* gotos = (void*)((char*)tk + 0x12b0968);
    MH_STATUS cgs = MH_CreateHook(gotos, (void*)&my_GotoScreen, (void**)&o_GotoScreen);
    MH_STATUS egs = (cgs == MH_OK) ? MH_EnableHook(gotos) : cgs;
    log_msg("=== GotoUIScreen 12b0968 hook tk=%p target=%p create=%d enable=%d", tk, gotos, (int)cgs, (int)egs);
    void* uigate = (void*)((char*)tk + 0x12a48b4);
    MH_STATUS cug = MH_CreateHook(uigate, (void*)&my_UiGate, (void**)&o_UiGate);
    MH_STATUS eug = (cug == MH_OK) ? MH_EnableHook(uigate) : cug;
    log_msg("=== UiGate 12a48b4 hook tk=%p target=%p create=%d enable=%d", tk, uigate, (int)cug, (int)eug);
    void* uidrawb = (void*)((char*)tk + 0x12a6c58);
    MH_STATUS cdb = MH_CreateHook(uidrawb, (void*)&my_UiDrawBase, (void**)&o_UiDrawBase);
    MH_STATUS edb = (cdb == MH_OK) ? MH_EnableHook(uidrawb) : cdb;
    log_msg("=== UiDrawBase 12a6c58 hook tk=%p target=%p create=%d enable=%d", tk, uidrawb, (int)cdb, (int)edb);
    log_msg("=== UiDrawBase trampoline=%p", (void*)o_UiDrawBase);
    void* uidrawc = (void*)((char*)tk + 0x12c4ffc);
    MH_STATUS cdc = MH_CreateHook(uidrawc, (void*)&my_UiDrawCtrl, (void**)&o_UiDrawCtrl);
    MH_STATUS edc = (cdc == MH_OK) ? MH_EnableHook(uidrawc) : cdc;
    log_msg("=== UiDrawCtrl 12c4ffc hook tk=%p target=%p create=%d enable=%d", tk, uidrawc, (int)cdc, (int)edc);
    void* uidrawl = (void*)((char*)tk + 0x12c6800);
    MH_STATUS cdl = MH_CreateHook(uidrawl, (void*)&my_UiDrawLabel, (void**)&o_UiDrawLabel);
    MH_STATUS edl = (cdl == MH_OK) ? MH_EnableHook(uidrawl) : cdl;
    log_msg("=== UiDrawLabel 12c6800 hook tk=%p target=%p create=%d enable=%d", tk, uidrawl, (int)cdl, (int)edl);
    void* uievt = (void*)((char*)tk + 0x12a9aec);
    MH_STATUS cue = MH_CreateHook(uievt, (void*)&my_UiEvt, (void**)&o_UiEvt);
    MH_STATUS eue = (cue == MH_OK) ? MH_EnableHook(uievt) : cue;
    log_msg("=== UiEvent 12a9aec hook tk=%p target=%p create=%d enable=%d tramp=%p", tk, uievt, (int)cue, (int)eue, (void*)o_UiEvt);
    void* cguim = (void*)((char*)tk + 0x1253e50);
    MH_STATUS ccm = MH_CreateHook(cguim, (void*)&my_CGuiMsg, (void**)&o_CGuiMsg);
    MH_STATUS ecm = (ccm == MH_OK) ? MH_EnableHook(cguim) : ccm;
    log_msg("=== CGUIImpl::OnMessage 1253e50 hook tk=%p target=%p create=%d enable=%d tramp=%p", tk, cguim, (int)ccm, (int)ecm, (void*)o_CGuiMsg);
    void* uidisp = (void*)((char*)tk + 0x12b2a1c);
    MH_STATUS cud = MH_CreateHook(uidisp, (void*)&my_UiDisp, (void**)&o_UiDisp);
    MH_STATUS eud = (cud == MH_OK) ? MH_EnableHook(uidisp) : cud;
    log_msg("=== CUIRootWin dispatch 12b2a1c hook tk=%p target=%p create=%d enable=%d tramp=%p", tk, uidisp, (int)cud, (int)eud, (void*)o_UiDisp);
}

static DWORD WINAPI worker(LPVOID param) {
    (void)param;
    Sleep(40);
    load_cfg();
    open_log();
    char c[160]; fmt_addr((void*)&worker, c, sizeof c);
    log_msg("=== archhook init pid=%lu self=%s cfg: wow64_2=%d features=%d reg=%d mattrs=%d fw=%d", GetCurrentProcessId(), c, g_cfg_spoof_wow64_2, g_cfg_spoof_features, g_cfg_spoof_reg, g_cfg_spoof_machineattrs, g_cfg_spoof_firmware);
    install_native_hooks();
    install_game_log_hook();
    /* d3dcap_early disabled for render diagnosis */
    render_diag_start();
    { extern void snap_start(void); snap_start(); }
    for (int i = 0; i < 9000; i++) { // ~180s
        if (i < 5 || i == 700 || i == 2000 || i == 4000 || i == 6000 || i == 50 || i == 100 || i == 200 || i == 300) dbglog("worker i=%d", i);
        {
            static LONG resumed;
            HMODULE tk = GetModuleHandleW(L"Top-Kart.dll");
            if (!resumed && tk) {
                void* mgr = *(void**)((char*)tk + 0x21714d8);
                if (mgr) {
                    HANDLE th = *(HANDLE*)((char*)mgr + 0x58);
                    if (th) {
                        DWORD old = ResumeThread(th);
                        InterlockedExchange(&resumed, 1);
                        log_msg("=== IMGSYS-RESUME mgr=%p thread=%p old_suspend=%ld err=%lu", mgr, th, (long)old, GetLastError());
                    }
                }
            }
        }
        try_hook_cgamemain();
        { dbglog("w%-4d scan_begin", i); scan_modules(); dbglog("w%-4d scan_done", i); }
        { dbglog("w%-4d net_begin", i); try_hook_network(); dbglog("w%-4d net_done", i); }
        render_diag_report();
        flush_lua_defer();
        Sleep(i < 200 ? 1 : 20);
    }
    log_msg("=== archhook worker exit");
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE hinst, DWORD reason, LPVOID reserved) {
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        g_self = hinst;
        g_self_base = (BYTE*)hinst;
        DisableThreadLibraryCalls(hinst);
        bind_hooks();
        HANDLE th = CreateThread(NULL, 0, worker, NULL, 0, NULL);
        if (th) CloseHandle(th);
    }
    return TRUE;
}

// ---- exports required by game modules ----
__declspec(dllexport) void* __cdecl stub_entry(void* p) { if (p) *(void**)p = 0; return p; }

typedef struct { ULONGLONG magic; void* raw; size_t size; } TCHeader;
#define TC_MAGIC 0x54434D414C4C4F43ULL
static void* tc_alloc(size_t size) {
    TCHeader* h = (TCHeader*)HeapAlloc(GetProcessHeap(), 0, sizeof(TCHeader) + (size ? size : 1));
    if (!h) return NULL;
    h->magic = TC_MAGIC; h->raw = h; h->size = size;
    return (void*)(h + 1);
}
static TCHeader* tc_hdr(void* p) {
    if (!p) return NULL;
    TCHeader* h = ((TCHeader*)p) - 1;
    if (h->magic != TC_MAGIC) return NULL;
    return h;
}
__declspec(dllexport) void* __cdecl tc_malloc(size_t n) { return tc_alloc(n); }
__declspec(dllexport) void __cdecl tc_free(void* p) { TCHeader* h = tc_hdr(p); if (h) { h->magic = 0; HeapFree(GetProcessHeap(), 0, h); } }
__declspec(dllexport) size_t __cdecl tc_malloc_size(void* p) { TCHeader* h = tc_hdr(p); return h ? h->size : 0; }
__declspec(dllexport) void* __cdecl tc_memalign(size_t align, size_t size) { (void)align; return tc_alloc(size); }
__declspec(dllexport) void* __cdecl tc_calloc(size_t n, size_t sz) { size_t t = n * sz; void* p = tc_alloc(t); if (p) memset(p, 0, t); return p; }
__declspec(dllexport) void* __cdecl tc_realloc(void* p, size_t sz) {
    if (!p) return tc_alloc(sz);
    TCHeader* h = tc_hdr(p); if (!h) return tc_alloc(sz);
    if (sz <= h->size) return p;
    void* np = tc_alloc(sz); if (!np) return NULL;
    memcpy(np, p, h->size); tc_free(p); return np;
}
__declspec(dllexport) void* __cdecl tc_new(size_t n) { return tc_alloc(n); }
__declspec(dllexport) void __cdecl tc_delete(void* p) { tc_free(p); }
