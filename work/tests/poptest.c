#include <windows.h>
#include <stdio.h>
int wmain(void) {
    SetCurrentDirectoryW(L"C:\\Mac\\Home\\Downloads\\PJs\\TXtrash\\work\\tests");
    SetLastError(0);
    HMODULE h = LoadLibraryW(L"faildll.dll");
    wprintf(L"Load faildll -> %p err=%lu\n", (void*)h, GetLastError());
    return 0;
}
