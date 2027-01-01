#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
    if (argc < 3) { printf("usage: injector <pid> <dllpath>\n"); return 2; }
    DWORD pid = (DWORD)atoi(argv[1]); const char *dll = argv[2];
    HANDLE h = OpenProcess(PROCESS_ALL_ACCESS, FALSE, pid);
    if (!h) { printf("OpenProcess(%lu) failed err=%lu\n", pid, GetLastError()); return 1; }
    SIZE_T n = strlen(dll) + 1;
    LPVOID mem = VirtualAllocEx(h, NULL, n, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!mem) { printf("VirtualAllocEx failed err=%lu\n", GetLastError()); return 1; }
    if (!WriteProcessMemory(h, mem, dll, n, NULL)) { printf("WriteProcessMemory failed err=%lu\n", GetLastError()); return 1; }
    HMODULE k = GetModuleHandleA("kernel32.dll");
    FARPROC ll = GetProcAddress(k, "LoadLibraryA");
    HANDLE th = CreateRemoteThread(h, NULL, 0, (LPTHREAD_START_ROUTINE)ll, mem, 0, NULL);
    if (!th) { printf("CreateRemoteThread failed err=%lu\n", GetLastError()); return 1; }
    WaitForSingleObject(th, 5000);
    DWORD code = 0; GetExitCodeThread(th, &code);
    printf("remote LoadLibraryA exit=%lu (0x%lx)\n", code, code);
    return 0;
}
