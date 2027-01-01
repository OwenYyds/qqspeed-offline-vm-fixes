#include <windows.h>
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID p) { (void)h; (void)p; if (reason == DLL_PROCESS_ATTACH) return FALSE; return TRUE; }
