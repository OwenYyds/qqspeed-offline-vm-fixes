#include <windows.h>
__declspec(dllexport) void* __cdecl stub_entry(void* p) { if (p) *(void**)p = 0; return p; }
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID p) { (void)h; (void)reason; (void)p; return TRUE; }
