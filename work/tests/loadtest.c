#include <windows.h>
#include <stdio.h>
int wmain(int argc, wchar_t** argv) {
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOOPENFILEERRORBOX);
    if (argc < 2) { wprintf(L"usage: loadtest dll...\n"); return 1; }
    for (int i = 1; i < argc; i++) {
        SetLastError(0);
        HMODULE h = LoadLibraryExW(argv[i], NULL, 0);
        DWORD e = GetLastError();
        wprintf(L"Load %-28s -> %p err=%lu\n", argv[i], (void*)h, e);
        fflush(stdout);
        if (h) {
            // try GetProcAddress for known exports
            if (wcsstr(argv[i], L"tcmalloc")) {
                const char* names[] = {"tc_free","tc_memalign","tc_malloc_size","tc_malloc",NULL};
                for (int j=0; names[j]; j++) wprintf(L"   %S -> %p\n", names[j], (void*)GetProcAddress(h, names[j]));
            }
            // don't FreeLibrary to avoid running DllMain detach issues
        }
    }
    return 0;
}
