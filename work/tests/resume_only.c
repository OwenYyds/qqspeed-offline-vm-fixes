#include <windows.h>
#include <stdio.h>
#include <stdarg.h>

static volatile LONG g_done = 0;
static void rlog(const char* fmt, ...) {
    char b[512]; int n = 0;
    va_list ap; va_start(ap, fmt); n = vsnprintf(b, sizeof(b), fmt, ap); va_end(ap);
    if (n < 0) return; if (n >= (int)sizeof(b)) n = sizeof(b)-1;
    HANDLE h = CreateFileA("C:\\Windows\\Temp\\resume_only.log", FILE_APPEND_DATA, FILE_SHARE_READ|FILE_SHARE_WRITE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h != INVALID_HANDLE_VALUE) { DWORD w=0; WriteFile(h,b,(DWORD)n,&w,NULL); CloseHandle(h); }
}
static DWORD WINAPI worker(LPVOID unused) {
    (void)unused;
    rlog("[%lu] resume-only worker start\r\n", GetCurrentThreadId());
    for (int i=0; i<3000 && !g_done; ++i) {
        HMODULE tk = GetModuleHandleA("Top-Kart.dll");
        if (tk) {
            unsigned char* base = (unsigned char*)tk;
            void* mgr = *(void**)(base + 0x21714d8);
            if (mgr) {
                HANDLE th = *(HANDLE*)((char*)mgr + 0x58);
                if (th && (ULONG_PTR)th > 0x10000) {
                    DWORD old = ResumeThread(th);
                    rlog("[%lu] mgr=%p thread=%p ResumeThread old_suspend=%ld err=%lu\r\n", GetCurrentThreadId(), mgr, th, (long)old, GetLastError());
                    if (old != (DWORD)-1) { g_done = 1; break; }
                }
            }
        }
        Sleep(10);
    }
    if (!g_done) rlog("[%lu] resume-only TIMEOUT\r\n", GetCurrentThreadId());
    return 0;
}
BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID reserved) {
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(h);
        HANDLE th = CreateThread(NULL, 0, worker, NULL, 0, NULL);
        if (th) CloseHandle(th);
    }
    return TRUE;
}

/* ABI compatibility with the original libtcmalloc_minimal.dll */
typedef struct { ULONGLONG magic; size_t size; } RO_HDR;
#define RO_MAGIC 0x524F54434D414C4CULL
static void* ro_alloc(size_t n) { RO_HDR* h=(RO_HDR*)HeapAlloc(GetProcessHeap(),0,sizeof(RO_HDR)+(n?n:1)); if(!h)return 0; h->magic=RO_MAGIC; h->size=n; return h+1; }
static RO_HDR* ro_hdr(void* p) { if(!p)return 0; RO_HDR* h=((RO_HDR*)p)-1; return h->magic==RO_MAGIC?h:0; }
__declspec(dllexport) void* __cdecl stub_entry(void* p) { if(p)*(void**)p=0; return p; }
__declspec(dllexport) void* __cdecl tc_malloc(size_t n) { return ro_alloc(n); }
__declspec(dllexport) void __cdecl tc_free(void* p) { RO_HDR* h=ro_hdr(p); if(h){h->magic=0;HeapFree(GetProcessHeap(),0,h);} }
__declspec(dllexport) size_t __cdecl tc_malloc_size(void* p) { RO_HDR* h=ro_hdr(p); return h?h->size:0; }
__declspec(dllexport) void* __cdecl tc_memalign(size_t a,size_t n) { (void)a; return ro_alloc(n); }
__declspec(dllexport) void* __cdecl tc_calloc(size_t n,size_t s) { size_t z=n*s; void* p=ro_alloc(z); if(p) memset(p,0,z); return p; }
__declspec(dllexport) void* __cdecl tc_realloc(void* p,size_t n) { if(!p)return ro_alloc(n); RO_HDR* h=ro_hdr(p); if(!h)return ro_alloc(n); if(n<=h->size)return p; void* q=ro_alloc(n); if(!q)return 0; memcpy(q,p,h->size); tc_free(p); return q; }
