#include <windows.h>
#include <stdio.h>
#include <wchar.h>
int wmain(int argc, wchar_t **argv) {
    const wchar_t *path = (argc > 1) ? argv[1] : L"version.dll";
    wprintf(L"plainver loading %ls\n", path); fflush(stdout);
    SetLastError(0);
    HMODULE h = LoadLibraryExW(path, NULL, 0);
    DWORD e = GetLastError();
    wprintf(L"plain LoadLibraryExW -> %p err=%lu\n", (void*)h, e); fflush(stdout);
    if (h) {
        FARPROC p1 = GetProcAddress(h, "GetFileVersionInfoW");
        FARPROC p2 = GetProcAddress(h, "VerQueryValueW");
        wprintf(L"GetProcAddress GetFileVersionInfoW=%p VerQueryValueW=%p\n", (void*)p1, (void*)p2); fflush(stdout);
        wchar_t full[MAX_PATH]; DWORD n = GetModuleFileNameW(h, full, MAX_PATH);
        wprintf(L"GetModuleFileName -> %ls\n", n ? full : L"(fail)"); fflush(stdout);
    }
    fflush(stdout);
    return 0;
}
