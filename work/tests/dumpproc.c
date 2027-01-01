#include <windows.h>
#include <dbghelp.h>
#include <stdio.h>
#include <stdlib.h>
typedef BOOL (WINAPI *MiniDumpWriteDump_t)(HANDLE, DWORD, HANDLE, MINIDUMP_TYPE, PMINIDUMP_EXCEPTION_INFORMATION, PMINIDUMP_USER_STREAM_INFORMATION, PMINIDUMP_CALLBACK_INFORMATION);
int wmain(int argc, wchar_t** argv) {
    if (argc < 3) { wprintf(L"usage: dumpproc pid out.dmp\n"); return 1; }
    DWORD pid = (DWORD)_wtoi(argv[1]);
    HANDLE h = OpenProcess(PROCESS_ALL_ACCESS, FALSE, pid);
    if (!h) { wprintf(L"OpenProcess err=%lu\n", GetLastError()); return 2; }
    HANDLE f = CreateFileW(argv[2], GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (f == INVALID_HANDLE_VALUE) { wprintf(L"CreateFile err=%lu\n", GetLastError()); return 3; }
    HMODULE dbg = LoadLibraryW(L"dbghelp.dll");
    if (!dbg) { wprintf(L"LoadLibrary dbghelp err=%lu\n", GetLastError()); return 4; }
    MiniDumpWriteDump_t fn = (MiniDumpWriteDump_t)(void*)GetProcAddress(dbg, "MiniDumpWriteDump");
    if (!fn) { wprintf(L"GetProcAddress err=%lu\n", GetLastError()); return 5; }
    MINIDUMP_TYPE type = (MINIDUMP_TYPE)(MiniDumpWithFullMemory | MiniDumpWithHandleData | MiniDumpWithUnloadedModules | MiniDumpWithProcessThreadData | MiniDumpWithFullMemoryInfo | MiniDumpWithThreadInfo | MiniDumpWithIndirectlyReferencedMemory);
    BOOL ok = fn(h, pid, f, type, NULL, NULL, NULL);
    DWORD e = GetLastError();
    CloseHandle(f); CloseHandle(h);
    wprintf(L"dump ok=%d err=%lu\n", ok, e);
    return ok ? 0 : 6;
}
