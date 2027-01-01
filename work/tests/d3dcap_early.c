// Early D3D9Ex capture hook: lives inside archhook (loaded via libtcmalloc_minimal.dll).
#define CINTERFACE
#define COBJMACROS
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <windows.h>
#include <d3d9.h>
#include <stdio.h>
#include <stdarg.h>
#include <string.h>
#include "MinHook.h"
#include "d3dcap_early.h"

static CRITICAL_SECTION g_dc_cs;
static HRESULT (WINAPI *g_dc_orig_present)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*);
static HRESULT (WINAPI *g_dc_orig_present_ex)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static HRESULT (WINAPI *g_dc_orig_swap_present)(IDirect3DSwapChain9*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static HRESULT (WINAPI *g_dc_tramp_present)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*);
static HRESULT (WINAPI *g_dc_tramp_present_ex)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static HRESULT (WINAPI *g_dc_tramp_swap_present)(IDirect3DSwapChain9*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static void *g_dc_hooked_present_target = NULL;
static void *g_dc_hooked_present_ex_target = NULL;
static void *g_dc_hooked_swap_present_target = NULL;
static HRESULT (WINAPI *g_dc_orig_get_swapchain)(IDirect3DDevice9Ex*, UINT, IDirect3DSwapChain9**);
static HRESULT (WINAPI *g_dc_orig_add_swapchain)(IDirect3DDevice9Ex*, D3DPRESENT_PARAMETERS*, IDirect3DSwapChain9**);
static DWORD g_dc_last_check = 0;
static volatile LONG g_dc_cap_count = 0;
static volatile LONG g_dc_present_calls = 0;
static volatile LONG g_dc_swap_present_calls = 0;

static void dc_log(const char *fmt, ...) {
    char buf[1024]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof(buf), fmt, ap); va_end(ap);
    FILE *f = fopen("C:\\Windows\\Temp\\d3dcap.log", "a");
    if (f) { SYSTEMTIME st; GetLocalTime(&st); fprintf(f, "[%02d:%02d:%02d.%03d] %s\n", st.wHour, st.wMinute, st.wSecond, st.wMilliseconds, buf); fclose(f); }
}

static void dc_save_bmp(const char *path, int w, int h, int pitch, const unsigned char *bits) {
    FILE *f = fopen(path, "wb"); if (!f) { dc_log("save_bmp fopen failed err=%lu", GetLastError()); return; }
    int rowsz = w * 4; int imgsz = rowsz * h;
    BITMAPFILEHEADER bf; BITMAPINFOHEADER bi; memset(&bf,0,sizeof(bf)); memset(&bi,0,sizeof(bi));
    bf.bfType = 0x4D42; bf.bfOffBits = sizeof(bf)+sizeof(bi); bf.bfSize = bf.bfOffBits + imgsz;
    bi.biSize = sizeof(bi); bi.biWidth = w; bi.biHeight = h; bi.biPlanes = 1; bi.biBitCount = 32; bi.biCompression = BI_RGB; bi.biSizeImage = imgsz;
    fwrite(&bf,1,sizeof(bf),f); fwrite(&bi,1,sizeof(bi),f);
    unsigned char *row = (unsigned char*)malloc(rowsz);
    for (int y = 0; y < h; y++) {
        const unsigned char *src = bits + (h - 1 - y) * pitch;
        memcpy(row, src, rowsz);
        for (int x = 3; x < rowsz; x += 4) row[x] = 0xFF;
        fwrite(row, 1, rowsz, f);
    }
    free(row); fclose(f);
    dc_log("saved %s %dx%d pitch=%d", path, w, h, pitch);
}

static void dc_do_capture(IDirect3DDevice9Ex *dev) {
    if (!dev) return;
    IDirect3DSurface9 *back = NULL, *sys = NULL, *rt = NULL;
    HRESULT hr = dev->lpVtbl->GetBackBuffer(dev, 0, 0, D3DBACKBUFFER_TYPE_MONO, &back);
    if (FAILED(hr) || !back) { dc_log("GetBackBuffer hr=%08lx", hr); return; }
    D3DSURFACE_DESC sd; memset(&sd,0,sizeof(sd)); back->lpVtbl->GetDesc(back, &sd);
    dc_log("capture back=%p %ux%u fmt=%u", back, sd.Width, sd.Height, (unsigned)sd.Format);
    hr = dev->lpVtbl->CreateOffscreenPlainSurface(dev, sd.Width, sd.Height, D3DFMT_A8R8G8B8, D3DPOOL_SYSTEMMEM, &sys, NULL);
    if (FAILED(hr) || !sys) { dc_log("CreateOffscreenPlainSurface hr=%08lx", hr); back->lpVtbl->Release(back); return; }
    hr = dev->lpVtbl->GetRenderTargetData(dev, back, sys);
    if (FAILED(hr)) {
        dc_log("GetRenderTargetData(back) hr=%08lx, trying StretchRect", hr);
        hr = dev->lpVtbl->CreateRenderTarget(dev, sd.Width, sd.Height, sd.Format, D3DMULTISAMPLE_NONE, 0, FALSE, &rt, NULL);
        if (SUCCEEDED(hr) && rt) {
            hr = dev->lpVtbl->StretchRect(dev, back, NULL, rt, NULL, D3DTEXF_NONE);
            dc_log("StretchRect hr=%08lx", hr);
            if (SUCCEEDED(hr)) { hr = dev->lpVtbl->GetRenderTargetData(dev, rt, sys); dc_log("GetRenderTargetData(rt) hr=%08lx", hr); }
        }
    }
    if (SUCCEEDED(hr)) {
        D3DLOCKED_RECT lr; memset(&lr,0,sizeof(lr));
        hr = sys->lpVtbl->LockRect(sys, &lr, NULL, D3DLOCK_READONLY);
        if (SUCCEEDED(hr)) {
            char path[128]; snprintf(path, sizeof(path), "C:\\Windows\\Temp\\game_cap_%ld.bmp", InterlockedIncrement(&g_dc_cap_count));
            dc_save_bmp(path, sd.Width, sd.Height, lr.Pitch, (const unsigned char*)lr.pBits);
            sys->lpVtbl->UnlockRect(sys);
        } else dc_log("LockRect hr=%08lx", hr);
    }
    if (rt) rt->lpVtbl->Release(rt);
    if (sys) sys->lpVtbl->Release(sys);
    back->lpVtbl->Release(back);
}

static void dc_maybe_capture(IDirect3DDevice9Ex *dev) {
    if (!g_dc_cs.DebugInfo) return;
    if (TryEnterCriticalSection(&g_dc_cs)) {
        DWORD now = GetTickCount();
        if (now - g_dc_last_check > 200) {
            g_dc_last_check = now;
            if (GetFileAttributesA("C:\\Windows\\Temp\\d3dcap_now.txt") != INVALID_FILE_ATTRIBUTES) {
                DeleteFileA("C:\\Windows\\Temp\\d3dcap_now.txt");
                dc_do_capture(dev);
            }
        }
        LeaveCriticalSection(&g_dc_cs);
    }
}

static HRESULT WINAPI dc_my_present(IDirect3DDevice9Ex *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty) {
    if (InterlockedIncrement(&g_dc_present_calls) == 1) dc_log("first Present call dev=%p", dev);
    dc_maybe_capture(dev);
    return g_dc_orig_present(dev, src, dst, hwnd, dirty);
}

static HRESULT WINAPI dc_my_present_ex(IDirect3DDevice9Ex *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty, DWORD flags) {
    if (InterlockedIncrement(&g_dc_present_calls) == 1) dc_log("first PresentEx call dev=%p flags=%lu", dev, flags);
    dc_maybe_capture(dev);
    return g_dc_orig_present_ex(dev, src, dst, hwnd, dirty, flags);
}

static void dc_patch_swapchain(IDirect3DSwapChain9 *sc);

static HRESULT WINAPI dc_my_swap_present(IDirect3DSwapChain9 *sc, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty, DWORD flags) {
    if (InterlockedIncrement(&g_dc_swap_present_calls) == 1) dc_log("first SwapChain::Present call sc=%p flags=%lu", sc, flags);
    if (TryEnterCriticalSection(&g_dc_cs)) {
        DWORD now = GetTickCount();
        if (now - g_dc_last_check > 200) {
            g_dc_last_check = now;
            if (GetFileAttributesA("C:\\Windows\\Temp\\d3dcap_now.txt") != INVALID_FILE_ATTRIBUTES) {
                DeleteFileA("C:\\Windows\\Temp\\d3dcap_now.txt");
                IDirect3DDevice9 *d9 = NULL;
                if (SUCCEEDED(sc->lpVtbl->GetDevice(sc, &d9)) && d9) {
                    dc_do_capture((IDirect3DDevice9Ex*)d9);
                    d9->lpVtbl->Release(d9);
                }
            }
        }
        LeaveCriticalSection(&g_dc_cs);
    }
    return g_dc_orig_swap_present(sc, src, dst, hwnd, dirty, flags);
}

static void dc_patch_swapchain(IDirect3DSwapChain9 *sc) {
    if (!sc) return;
    void **oldvt = *(void***)sc;
    dc_log("patch_swapchain sc=%p oldvt=%p slot3=%p", sc, oldvt, oldvt[3]);
    if (!g_dc_hooked_swap_present_target && oldvt[3]) {
        MH_STATUS s = MH_CreateHook(oldvt[3], (void*)&dc_my_swap_present, (void**)&g_dc_tramp_swap_present);
        dc_log("MH target SwapChain::Present create=%d", (int)s);
        if (s == MH_OK) {
            MH_STATUS e = MH_EnableHook(oldvt[3]);
            dc_log("MH target SwapChain::Present enable=%d", (int)e);
            if (e == MH_OK) { g_dc_hooked_swap_present_target = oldvt[3]; g_dc_orig_swap_present = g_dc_tramp_swap_present; }
        }
    }
    DWORD old = 0;
    if (VirtualProtect(&oldvt[3], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        g_dc_orig_swap_present = (HRESULT (WINAPI*)(IDirect3DSwapChain9*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD))oldvt[3];
        oldvt[3] = (void*)&dc_my_swap_present;
        // keep the vtable page writable: restoring protection caused xtajit to drop the patch
        dc_log("PATCHED SwapChain::Present slot %p orig=%p new=%p oldprot=%lx (left RWX)", &oldvt[3], g_dc_orig_swap_present, dc_my_swap_present, old);
    } else dc_log("VirtualProtect sc slot failed err=%lu", GetLastError());
}

static HRESULT WINAPI dc_my_get_swapchain(IDirect3DDevice9Ex *dev, UINT idx, IDirect3DSwapChain9 **out) {
    HRESULT hr = g_dc_orig_get_swapchain(dev, idx, out);
    dc_log("my_GetSwapChain idx=%u hr=%08lx out=%p", idx, hr, out ? *out : NULL);
    if (SUCCEEDED(hr) && out && *out) dc_patch_swapchain(*out);
    return hr;
}

static HRESULT WINAPI dc_my_add_swapchain(IDirect3DDevice9Ex *dev, D3DPRESENT_PARAMETERS *pp, IDirect3DSwapChain9 **out) {
    HRESULT hr = g_dc_orig_add_swapchain(dev, pp, out);
    dc_log("my_CreateAdditionalSwapChain hr=%08lx out=%p", hr, out ? *out : NULL);
    if (SUCCEEDED(hr) && out && *out) dc_patch_swapchain(*out);
    return hr;
}

typedef HRESULT (WINAPI *CreateDeviceEx_t)(IDirect3D9Ex*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, D3DDISPLAYMODEEX*, IDirect3DDevice9Ex**);
typedef HRESULT (WINAPI *CreateDevice_t)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, IDirect3DDevice9**);
static CreateDeviceEx_t g_dc_orig_create_ex;
static CreateDevice_t g_dc_orig_create;

static void dc_patch_device(IDirect3DDevice9Ex *dev) {
    if (!dev) return;
    void **oldvt = *(void***)dev;
    dc_log("patch_device dev=%p oldvt=%p slot17=%p slot121=%p", dev, oldvt, oldvt[17], oldvt[121]);
    g_dc_orig_present = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*))oldvt[17];
    g_dc_orig_present_ex = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD))oldvt[121];
    // Inline-hook the original target functions themselves: xtajit may restore the heap vtable slots,
    // but the d3d9 x64 stub targets stay fixed for the life of the device.
    if (!g_dc_hooked_present_target && oldvt[17]) {
        MH_STATUS s = MH_CreateHook(oldvt[17], (void*)&dc_my_present, (void**)&g_dc_tramp_present);
        dc_log("MH target Present create=%d", (int)s);
        if (s == MH_OK) {
            MH_STATUS e = MH_EnableHook(oldvt[17]);
            dc_log("MH target Present enable=%d", (int)e);
            if (e == MH_OK) { g_dc_hooked_present_target = oldvt[17]; g_dc_orig_present = g_dc_tramp_present; }
        }
    }
    if (!g_dc_hooked_present_ex_target && oldvt[121]) {
        MH_STATUS s = MH_CreateHook(oldvt[121], (void*)&dc_my_present_ex, (void**)&g_dc_tramp_present_ex);
        dc_log("MH target PresentEx create=%d", (int)s);
        if (s == MH_OK) {
            MH_STATUS e = MH_EnableHook(oldvt[121]);
            dc_log("MH target PresentEx enable=%d", (int)e);
            if (e == MH_OK) { g_dc_hooked_present_ex_target = oldvt[121]; g_dc_orig_present_ex = g_dc_tramp_present_ex; }
        }
    }
    /* BeginScene/EndScene inline hooks removed: MinHook on xtajit/ARM64EC d3d9 targets caused 0xc000001d. */
    g_dc_orig_get_swapchain = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, UINT, IDirect3DSwapChain9**))oldvt[14];
    g_dc_orig_add_swapchain = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, D3DPRESENT_PARAMETERS*, IDirect3DSwapChain9**))oldvt[13];
    DWORD old = 0;
    if (VirtualProtect(&oldvt[13], sizeof(void*) * 2, PAGE_EXECUTE_READWRITE, &old)) {
        oldvt[13] = (void*)&dc_my_add_swapchain;
        oldvt[14] = (void*)&dc_my_get_swapchain;
        dc_log("PATCHED AddSwapChain/GetSwapChain oldprot=%lx (left RWX)", old);
    } else dc_log("VirtualProtect dev slots13-14 failed err=%lu", GetLastError());
    if (VirtualProtect(&oldvt[17], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        oldvt[17] = (void*)&dc_my_present;
        dc_log("PATCHED Present slot %p orig=%p new=%p oldprot=%lx (left RWX)", &oldvt[17], g_dc_orig_present, dc_my_present, old);
    } else dc_log("VirtualProtect dev slot17 failed err=%lu", GetLastError());
    if (VirtualProtect(&oldvt[121], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        oldvt[121] = (void*)&dc_my_present_ex;
        dc_log("PATCHED PresentEx slot %p orig=%p new=%p oldprot=%lx (left RWX)", &oldvt[121], g_dc_orig_present_ex, dc_my_present_ex, old);
    } else dc_log("VirtualProtect dev slot121 failed err=%lu", GetLastError());
    // Patch the existing swap chain 0 immediately.
    if (g_dc_orig_get_swapchain) {
        IDirect3DSwapChain9 *sc = NULL;
        HRESULT shr = g_dc_orig_get_swapchain(dev, 0, &sc);
        dc_log("initial GetSwapChain(0) hr=%08lx sc=%p", shr, sc);
        if (SUCCEEDED(shr) && sc) { dc_patch_swapchain(sc); sc->lpVtbl->Release(sc); }
    }
}

static HRESULT WINAPI dc_my_create_ex(IDirect3D9Ex *d3d, UINT adapter, D3DDEVTYPE type, HWND hwnd, DWORD flags, D3DPRESENT_PARAMETERS *pp, D3DDISPLAYMODEEX *mode, IDirect3DDevice9Ex **out) {
    HRESULT hr = g_dc_orig_create_ex(d3d, adapter, type, hwnd, flags, pp, mode, out);
    dc_log("my_CreateDeviceEx hr=%08lx out=%p pp=%ux%u fmt=%u windowed=%lu", hr, out ? *out : NULL, pp ? pp->BackBufferWidth : 0, pp ? pp->BackBufferHeight : 0, pp ? (unsigned)pp->BackBufferFormat : 0, pp ? pp->Windowed : 0);
    if (SUCCEEDED(hr) && out && *out) dc_patch_device(*out);
    return hr;
}

static HRESULT WINAPI dc_my_create(IDirect3D9 *d3d, UINT adapter, D3DDEVTYPE type, HWND hwnd, DWORD flags, D3DPRESENT_PARAMETERS *pp, IDirect3DDevice9 **out) {
    HRESULT hr = g_dc_orig_create(d3d, adapter, type, hwnd, flags, pp, out);
    dc_log("my_CreateDevice hr=%08lx out=%p", hr, out ? *out : NULL);
    if (SUCCEEDED(hr) && out && *out) dc_patch_device((IDirect3DDevice9Ex*)*out);
    return hr;
}

static void dc_patch_d3d(IDirect3D9Ex *d3d) {
    if (!d3d) return;
    void **vt = *(void***)d3d;
    dc_log("patch_d3d d3d=%p vt=%p slot16=%p slot20=%p", d3d, vt, vt[16], vt[20]);
    DWORD old = 0;
    if (vt[20] != (void*)&dc_my_create_ex && VirtualProtect(&vt[20], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        g_dc_orig_create_ex = (CreateDeviceEx_t)vt[20];
        vt[20] = (void*)&dc_my_create_ex;
        VirtualProtect(&vt[20], sizeof(void*), old, &old);
        FlushInstructionCache(GetCurrentProcess(), &vt[20], sizeof(void*));
        dc_log("PATCHED CreateDeviceEx slot %p orig=%p new=%p", &vt[20], g_dc_orig_create_ex, dc_my_create_ex);
    } else dc_log("patch CreateDeviceEx failed or already patched slot=%p", vt[20]);
    if (vt[16] != (void*)&dc_my_create && VirtualProtect(&vt[16], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        g_dc_orig_create = (CreateDevice_t)vt[16];
        vt[16] = (void*)&dc_my_create;
        VirtualProtect(&vt[16], sizeof(void*), old, &old);
        FlushInstructionCache(GetCurrentProcess(), &vt[16], sizeof(void*));
        dc_log("PATCHED CreateDevice slot %p orig=%p new=%p", &vt[16], g_dc_orig_create, dc_my_create);
    } else dc_log("patch CreateDevice failed or already patched slot=%p", vt[16]);
}

static HRESULT (WINAPI *g_dc_orig_create9ex)(UINT, IDirect3D9Ex**);
static HRESULT WINAPI dc_my_create9ex(UINT sdk, IDirect3D9Ex **out) {
    HRESULT hr = g_dc_orig_create9ex(sdk, out);
    dc_log("my_Direct3DCreate9Ex hr=%08lx out=%p", hr, out ? *out : NULL);
    if (SUCCEEDED(hr) && out && *out) dc_patch_d3d(*out);
    return hr;
}

static DWORD WINAPI dc_wait_thread(LPVOID unused) {
    (void)unused;
    dc_log("early hook thread start");
    // Load d3d9.dll ourselves and install the hook before the game can call it.
    HMODULE early = GetModuleHandleA("d3d9.dll");
    if (!early) early = LoadLibraryA("d3d9.dll");
    dc_log("early d3d9=%p err=%lu", early, GetLastError());
    for (int i = 0; i < 6000; i++) {
        HMODULE d3d9 = GetModuleHandleA("d3d9.dll");
        if (d3d9) {
            void *p = (void*)GetProcAddress(d3d9, "Direct3DCreate9Ex");
            dc_log("d3d9=%p Direct3DCreate9Ex=%p", d3d9, p);
            if (p) {
                MH_STATUS s = MH_CreateHook(p, (void*)&dc_my_create9ex, (void**)&g_dc_orig_create9ex);
                dc_log("MH_CreateHook Direct3DCreate9Ex -> %d", (int)s);
                if (s == MH_OK) { MH_STATUS e = MH_EnableHook(p); dc_log("MH_EnableHook Direct3DCreate9Ex -> %d", (int)e); }
                return 0;
            }
        }
        Sleep(50);
    }
    dc_log("early hook timeout waiting d3d9.dll");
    return 0;
}

void d3dcap_early_start(void) {
    InitializeCriticalSection(&g_dc_cs);
    HANDLE th = CreateThread(NULL, 0, dc_wait_thread, NULL, 0, NULL);
    if (th) CloseHandle(th);
}
