#include <windows.h>
__declspec(dllexport) int dummy_export(void) { return 42; }
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID p) { (void)h; (void)p; if (reason == DLL_PROCESS_ATTACH) return FALSE; return TRUE; }
