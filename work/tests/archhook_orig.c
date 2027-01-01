// archhook.c - logging + optional spoofing DLL loaded via libtcmalloc_minimal.dll slot
#include <windows.h>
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

// forward declarations of hook functions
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
    if (strstr(name, "Reg")) dll = L"advapi32.dll";
    else if (strncmp(name, "Nt", 2) == 0 || strcmp(name, "RtlGetVersion") == 0) dll = L"ntdll.dll";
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

static FARPROC WINAPI hook_GetProcAddress(HMODULE h, LPCSTR name) {
    char c[160]; fmt_addr(__builtin_return_address(0), c, sizeof c);
    FARPROC real = GetProcAddress(h, name);
    if (name) {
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
static int patch_module(BYTE* base, const wchar_t* modname, const wchar_t* modpath) {
    if (!base) return 0;
    __try {
        IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)base;
        if (dos->e_magic != IMAGE_DOS_SIGNATURE) return 0;
        IMAGE_NT_HEADERS64* nt = (IMAGE_NT_HEADERS64*)(base + dos->e_lfanew);
        if (nt->Signature != IMAGE_NT_SIGNATURE || nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC) return 0;
        IMAGE_DATA_DIRECTORY dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
        if (!dir.VirtualAddress || !dir.Size) return 0;
        IMAGE_IMPORT_DESCRIPTOR* imp = (IMAGE_IMPORT_DESCRIPTOR*)(base + dir.VirtualAddress);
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
                if (VirtualProtect(&ft->u1.Function, sizeof(void*), PAGE_READWRITE, &oldp)) {
                    ft->u1.Function = (ULONGLONG)e->hook;
                    VirtualProtect(&ft->u1.Function, sizeof(void*), oldp, &oldp);
                    patched++;
                    log_msg("IAT patched %ls (%ls!%s) old=%p -> %p", modname, dll, fname, cur, e->hook);
                }
            }
        }
        return patched;
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        return -1;
    }
}

static void scan_modules(void) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPMODULE | TH32CS_SNAPMODULE32, GetCurrentProcessId());
    if (snap == INVALID_HANDLE_VALUE) return;
    MODULEENTRY32W me; me.dwSize = sizeof(me);
    if (Module32FirstW(snap, &me)) {
        do {
            if (me.modBaseAddr == g_self_base) continue;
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

static DWORD WINAPI worker(LPVOID param) {
    (void)param;
    Sleep(40);
    load_cfg();
    open_log();
    char c[160]; fmt_addr((void*)&worker, c, sizeof c);
    log_msg("=== archhook init pid=%lu self=%s cfg: wow64_2=%d features=%d reg=%d mattrs=%d fw=%d log=%ls", GetCurrentProcessId(), c, g_cfg_spoof_wow64_2, g_cfg_spoof_features, g_cfg_spoof_reg, g_cfg_spoof_machineattrs, g_cfg_spoof_firmware, g_log_path);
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
        g_self_base = (BYTE*)&DllMain;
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
