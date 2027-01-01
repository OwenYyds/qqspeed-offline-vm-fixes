// archhook.c - logging + optional spoofing DLL loaded via libtcmalloc_minimal.dll slot
#include <windows.h>
#include "MinHook.h"
#include <winternl.h>
#include <tlhelp32.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <wchar.h>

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

static void log_msg(const char* fmt, ...) {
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
    if (o_nt_RtlExitUserProcess) o_nt_RtlExitUserProcess(st);
}
static NTSTATUS NTAPI my_NtTerminateProcess(HANDLE h, NTSTATUS st) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    void* bt[16]; USHORT n = RtlCaptureStackBackTrace(0, 16, bt, NULL);
    char bts[420]; int pos = 0; bts[0] = 0;
    for (USHORT i = 0; i < n && i < 10 && pos < 300; i++) { char t[160]; fmt_addr(bt[i], t, sizeof t); pos += snprintf(bts + pos, sizeof(bts) - pos, "%s%s", i ? " | " : "", t); }
    log_msg("CALL NtTerminateProcess caller=%s h=%p status=%08lx bt=%s", c, h, (unsigned long)st, bts);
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
    NTSTATUS st = o_nt_LdrLoadDll ? o_nt_LdrLoadDll(path, flags, name, out) : (NTSTATUS)0xC0000135L;
    log_msg("CALL LdrLoadDll caller=%s name=%s -> st=%08lx base=%p", c, nb, (unsigned long)st, (out ? *out : NULL));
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
    ms = MH_EnableHook(MH_ALL_HOOKS);
    log_msg("=== MH_EnableHook -> %d", (int)ms);
}

static DWORD WINAPI worker(LPVOID param) {
    (void)param;
    Sleep(40);
    load_cfg();
    open_log();
    char c[160]; fmt_addr((void*)&worker, c, sizeof c);
    log_msg("=== archhook init pid=%lu self=%s cfg: wow64_2=%d features=%d reg=%d mattrs=%d fw=%d", GetCurrentProcessId(), c, g_cfg_spoof_wow64_2, g_cfg_spoof_features, g_cfg_spoof_reg, g_cfg_spoof_machineattrs, g_cfg_spoof_firmware);
    install_native_hooks();
    for (int i = 0; i < 9000; i++) { // ~180s
        scan_modules();
        Sleep(20);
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
