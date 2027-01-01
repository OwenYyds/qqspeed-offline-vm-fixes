#include <windows.h>
#include <stdint.h>
#include <stddef.h>

static HANDLE g_heap = NULL;
static HANDLE tc_heap(void) { if (!g_heap) g_heap = GetProcessHeap(); return g_heap; }
#define TC_MAGIC 0x54434D414C4C4F43ULL

__declspec(dllexport) void* __cdecl stub_entry(void* p) {
    if (p) *(void**)p = NULL;
    return p;
}

__declspec(dllexport) void* __cdecl tc_memalign(size_t align, size_t size) {
    if (align < 16) align = 16;
    if ((align & (align - 1)) != 0) {
        size_t a = 16;
        while (a < align && a != 0) a <<= 1;
        align = a ? a : 16;
    }
    if (size > (size_t)-1 - align - 32) return NULL;
    size_t total = size + align + 32;
    unsigned char* raw = (unsigned char*)HeapAlloc(tc_heap(), 0, total);
    if (!raw) return NULL;
    uintptr_t p = ((uintptr_t)raw + 16 + align - 1) & ~(uintptr_t)(align - 1);
    ((uint64_t*)p)[-2] = TC_MAGIC;
    ((uint64_t*)p)[-1] = (uint64_t)(uintptr_t)raw;
    ((uint64_t*)p)[-3] = (uint64_t)size;
    return (void*)p;
}

__declspec(dllexport) void __cdecl tc_free(void* ptr) {
    if (!ptr) return;
    uint64_t* q = (uint64_t*)ptr;
    if (q[-2] == TC_MAGIC) {
        void* raw = (void*)(uintptr_t)q[-1];
        if (raw) HeapFree(tc_heap(), 0, raw);
        return;
    }
    HeapFree(tc_heap(), 0, ptr);
}

__declspec(dllexport) size_t __cdecl tc_malloc_size(void* ptr) {
    if (!ptr) return 0;
    uint64_t* q = (uint64_t*)ptr;
    if (q[-2] == TC_MAGIC) return (size_t)q[-3];
    return (size_t)HeapSize(tc_heap(), 0, ptr);
}

__declspec(dllexport) void* __cdecl tc_malloc(size_t size) { return tc_memalign(16, size); }
__declspec(dllexport) void* __cdecl tc_calloc(size_t n, size_t size) {
    size_t total;
    if (n != 0 && size > (size_t)-1 / n) return NULL;
    total = n * size;
    void* p = tc_memalign(16, total);
    if (p) memset(p, 0, total);
    return p;
}
__declspec(dllexport) void* __cdecl tc_realloc(void* ptr, size_t size) {
    if (!ptr) return tc_memalign(16, size);
    if (size == 0) { tc_free(ptr); return NULL; }
    size_t old = tc_malloc_size(ptr);
    void* np = tc_memalign(16, size);
    if (!np) return NULL;
    size_t copy = old < size ? old : size;
    memcpy(np, ptr, copy);
    tc_free(ptr);
    return np;
}
__declspec(dllexport) void* __cdecl tc_new(size_t size) { return tc_malloc(size); }
__declspec(dllexport) void __cdecl tc_delete(void* ptr) { tc_free(ptr); }

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID p) { (void)h; (void)reason; (void)p; return TRUE; }
