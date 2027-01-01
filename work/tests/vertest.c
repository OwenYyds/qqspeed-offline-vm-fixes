#include <windows.h>
#include <stdio.h>
#include <wchar.h>
int wmain(int argc, wchar_t **argv) {
    const wchar_t *path = (argc > 1) ? argv[1] : L"version.dll";
    wprintf(L"loading %ls\n", path); fflush(stdout);
    SetLastError(0);
    HMODULE h = LoadLibraryW(path);
    DWORD e = GetLastError();
    printf("LoadLibraryW -> %p err=%lu\n", (void*)h, e); fflush(stdout);
    if (h) {
        DWORD dummy = 0;
        DWORD sz = GetFileVersionInfoSizeA("GameApp.exe", &dummy);
        printf("GetFileVersionInfoSizeA -> %lu err=%lu\n", sz, GetLastError()); fflush(stdout);
        Sleep(1000);
        BOOL ok = FreeLibrary(h);
        printf("FreeLibrary -> %d err=%lu\n", ok, GetLastError()); fflush(stdout);
    }
    printf("vertest done\n"); fflush(stdout);
    return 0;
}
