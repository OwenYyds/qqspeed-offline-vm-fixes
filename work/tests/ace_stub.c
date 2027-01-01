#include <windows.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>

static void alog(const char* fmt, ...) {
    HANDLE h = CreateFileW(L"C:\\Windows\\Temp\\ace_stub.log", FILE_APPEND_DATA, FILE_SHARE_READ|FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h == INVALID_HANDLE_VALUE) return;
    char b[1024]; int n = snprintf(b, sizeof b, "[%lu] ", GetCurrentThreadId());
    va_list ap; va_start(ap, fmt); int m = vsnprintf(b+n, sizeof b - n, fmt, ap); va_end(ap);
    if (m > 0) { n += m; if (n > (int)sizeof b - 3) n = sizeof b - 3; b[n++]='\r'; b[n++]='\n'; DWORD w; WriteFile(h, b, n, &w, NULL); }
    CloseHandle(h);
}
static long long stub_ret(void) {
    char buf[64] = {0}; DWORD r = 0;
    HANDLE h = CreateFileW(L"C:\\Windows\\Temp\\ace_stub_ret.txt", GENERIC_READ, FILE_SHARE_READ|FILE_SHARE_WRITE, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h != INVALID_HANDLE_VALUE) { ReadFile(h, buf, sizeof buf - 1, &r, NULL); CloseHandle(h); }
    if (buf[0] == '1') return 1;
    return 0;
}
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID res) {
    (void)res;
    if (reason == DLL_PROCESS_ATTACH) { DisableThreadLibraryCalls(h); alog("DllMain attach self=%p retcfg=%lld", h, stub_ret()); }
    return TRUE;
}
#define F(n) __declspec(dllexport) long long __cdecl n(void* a, void* b, void* c, void* d) { \
    void* ret = __builtin_return_address(0); void** st = (void**)__builtin_frame_address(0); \
    long long r = stub_ret(); \
    alog(#n " a=%p b=%p c=%p d=%p ret=%p caller=%p stk5=%p stk6=%p -> %lld", a,b,c,d,ret, ret, st ? st[6] : 0, st ? st[7] : 0, r); return r; }
F(InitAceClient)
F(InitAceClient0)
F(InitAceClient2)
F(InitAceClient3)
F(InitAceClient4)
F(NullExportFunction)
__declspec(dllexport) long long __cdecl InitAceClient5(void* a, void* b, void* c, void* d) {
    void* ret = __builtin_return_address(0); void** st = (void**)__builtin_frame_address(0);
    long long r = 0; /* ACE 初始化成功码；CTopKart::InitUILib 要求返回 0 */
    alog("InitAceClient5 a=%p b=%p c=%p d=%p ret=%p caller=%p stk5=%p stk6=%p -> %lld", a,b,c,d,ret, ret, st ? st[6] : 0, st ? st[7] : 0, r); return r;
}
