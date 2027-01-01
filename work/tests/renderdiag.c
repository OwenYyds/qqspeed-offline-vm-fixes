// Render diagnostics: hook Direct3DCreate9Ex, CreateDeviceEx, CreateDevice, Present/PresentEx,
// BeginScene/EndScene, EndStateBlock, Clear, SetViewport. Logs to C:\Windows\Temp\render.log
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

static void patch_dev_extra(IDirect3DDevice9 *dev);
static CRITICAL_SECTION g_r_cs;
static DWORD g_r_start;
static volatile LONG g_r_present, g_r_presentex, g_r_begin, g_r_end, g_r_clear, g_r_vp, g_r_dev, g_r_d3d9, g_r_c9ex;
static volatile LONG g_r_last_log;
static volatile LONG g_r_dev_err;
static volatile LONG g_r_activity;
static volatile LONG g_x_draw, g_x_drawi, g_x_drawup, g_x_drawiup, g_x_drawfail;
static volatile LONG g_x_ctex, g_x_ctex_ok, g_x_ctex_fail;
static volatile LONG g_x_vb, g_x_vb_ok, g_x_vb_fail;
static volatile LONG g_x_ib, g_x_ib_ok, g_x_ib_fail;
static volatile LONG g_x_rt, g_x_rt_ok, g_x_rt_fail;
static volatile LONG g_x_ops, g_x_ops_ok, g_x_ops_fail;
static volatile LONG g_x_zs, g_x_zs_ok, g_x_zs_fail;
static volatile LONG g_x_vs, g_x_vs_ok, g_x_vs_fail;
static volatile LONG g_x_ps, g_x_ps_ok, g_x_ps_fail;
static volatile LONG g_x_vdecl, g_x_vdecl_ok, g_x_vdecl_fail;
static volatile LONG g_x_setrs, g_x_setrs_fail;
static volatile LONG g_x_settex, g_x_settex_nz, g_x_settex_fail;
static volatile LONG g_x_setvs, g_x_setvs_nz, g_x_setvs_fail;
static volatile LONG g_x_setps, g_x_setps_nz, g_x_setps_fail;
static volatile LONG g_x_setfvf, g_x_setfvf_nz, g_x_setfvf_fail;
static volatile LONG g_x_setdecl, g_x_setdecl_nz, g_x_setdecl_fail;
static volatile LONG g_x_setstream, g_x_setstream_nz, g_x_setstream_fail;
static volatile LONG g_x_setidx, g_x_setidx_nz, g_x_setidx_fail;
static volatile LONG g_x_setrt, g_x_setrt_nz, g_x_setrt_fail;
static volatile LONG g_x_setzs, g_x_setzs_nz, g_x_setzs_fail;
static volatile LONG g_x_settr, g_x_settr_fail;
static volatile LONG g_x_setscissor, g_x_setscissor_fail;
static volatile LONG g_x_reset, g_x_repatched;
static volatile LONG g_rs_seen[256];
static void ** volatile g_watch_vt = NULL;
static volatile LONG g_watchdog_started = 0;
void render_diag_report(void);
static void ensure_device_patches(void);
static DWORD WINAPI diag_watchdog(LPVOID unused);
static void install_extra_hooks(void **vt);
static void start_watchdog(void);

static void rlog(const char *fmt, ...) {
    char buf[1024]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof(buf), fmt, ap); va_end(ap);
    EnterCriticalSection(&g_r_cs);
    FILE *f = fopen("C:\\Windows\\Temp\\render.log", "a");
    if (f) { SYSTEMTIME st; GetLocalTime(&st); fprintf(f, "[%02d:%02d:%02d.%03d] %s\n", st.wHour, st.wMinute, st.wSecond, st.wMilliseconds, buf); fclose(f); }
    LeaveCriticalSection(&g_r_cs);
}

static void __attribute__((noinline)) rlog_stack(const char *tag, long n) {
    void *fr[16];
    USHORT nf = CaptureStackBackTrace(0, 16, fr, NULL);
    uintptr_t tb = (uintptr_t)GetModuleHandleA("Top-Kart.dll");
    char buf[900];
    int off = snprintf(buf, sizeof(buf), "%s #%ld stack(%u):", tag, n, (unsigned)nf);
    for (USHORT i = 0; i < nf && off < (int)sizeof(buf) - 40; i++) {
        uintptr_t a = (uintptr_t)((void **)fr)[i];
        if (tb && a >= tb && a < tb + 0x04000000ULL)
            off += snprintf(buf + off, sizeof(buf) - off, " tk+0x%llx", (unsigned long long)(a - tb));
        else
            off += snprintf(buf + off, sizeof(buf) - off, " %p", fr[i]);
    }
    rlog("%s", buf);
}

static void rlog_present(const char *tag, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty, DWORD flags, HRESULT hr) {
    LONG n = InterlockedIncrement(&g_r_last_log);
    if (n <= 6 || (n % 300)==0) {
        rlog("%s #%ld src=(%ld,%ld-%ld,%ld) dst=(%ld,%ld-%ld,%ld) hwnd=%p dirty=%p flags=%08lx hr=%08lx",
             tag, n,
             src?src->left:-1, src?src->top:-1, src?src->right:-1, src?src->bottom:-1,
             dst?dst->left:-1, dst?dst->top:-1, dst?dst->right:-1, dst?dst->bottom:-1,
             hwnd, dirty, flags, (unsigned long)hr);
        if (hwnd) {
            RECT wr; GetClientRect(hwnd, &wr);
            rlog("%s   hwnd client=(%ld,%ld-%ld,%ld) visible=%d", tag, wr.left, wr.top, wr.right, wr.bottom, IsWindowVisible(hwnd));
        } else {
            rlog("%s   hwnd=NULL (default device window)", tag);
        }
    }
}

// ---- Direct3DCreate9 / Ex ----
typedef HRESULT (WINAPI *C9Ex_t)(UINT, IDirect3D9Ex**);
typedef IDirect3D9* (WINAPI *C9_t)(UINT);
static C9Ex_t o_C9Ex; static C9_t o_C9;
static HRESULT WINAPI my_C9Ex(UINT sdk, IDirect3D9Ex **out) {
    HRESULT hr = o_C9Ex(sdk, out);
    InterlockedIncrement(&g_r_c9ex);
    rlog("Direct3DCreate9Ex sdk=%08lx hr=%08lx out=%p", sdk, (unsigned long)hr, out?*out:NULL);
    return hr;
}
static IDirect3D9* WINAPI my_C9(UINT sdk) {
    IDirect3D9 *p = o_C9(sdk);
    InterlockedIncrement(&g_r_d3d9);
    rlog("Direct3DCreate9 sdk=%08lx ret=%p", sdk, p);
    return p;
}

// ---- device vtable hooks (installed per device) ----
static void *g_present_target, *g_presentex_target, *g_begin_target, *g_end_target, *g_clear_target, *g_vp_target;
static HRESULT (WINAPI *o_present)(IDirect3DDevice9*, const RECT*, const RECT*, HWND, const RGNDATA*);
static HRESULT (WINAPI *o_presentex)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static HRESULT (WINAPI *o_begin)(IDirect3DDevice9*);
static HRESULT (WINAPI *o_end)(IDirect3DDevice9*);
static HRESULT (WINAPI *o_clear)(IDirect3DDevice9*, DWORD, const D3DRECT*, DWORD, D3DCOLOR, float, DWORD);
static HRESULT (WINAPI *o_vp)(IDirect3DDevice9*, const D3DVIEWPORT9*);

static HRESULT WINAPI my_present(IDirect3DDevice9 *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty) {
    InterlockedIncrement(&g_r_activity);
    HRESULT hr = o_present(dev, src, dst, hwnd, dirty);
    LONG n = InterlockedIncrement(&g_r_present);
    rlog_present("Present", src, dst, hwnd, dirty, 0, hr);
    if (n <= 3 || (n % 1500) == 0) rlog_stack("Present", n);
    return hr;
}
static HRESULT WINAPI my_presentex(IDirect3DDevice9Ex *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty, DWORD flags) {
    InterlockedIncrement(&g_r_activity);
    HRESULT hr = o_presentex(dev, src, dst, hwnd, dirty, flags);
    LONG n = InterlockedIncrement(&g_r_presentex);
    rlog_present("PresentEx", src, dst, hwnd, dirty, flags, hr);
    if (n <= 3 || (n % 1500) == 0) rlog_stack("PresentEx", n);
    return hr;
}
static HRESULT WINAPI my_begin(IDirect3DDevice9 *dev) {
    InterlockedIncrement(&g_r_activity);
    LONG n = InterlockedIncrement(&g_r_begin);
    HRESULT hr = o_begin(dev);
    if (n <= 3 || (n % 500)==0) {
        rlog("BeginScene #%ld hr=%08lx dev=%p", n, (unsigned long)hr, dev);
        rlog_stack("BeginScene", n);
    }
    return hr;
}
static HRESULT WINAPI my_end(IDirect3DDevice9 *dev) {
    InterlockedIncrement(&g_r_activity);
    LONG n = InterlockedIncrement(&g_r_end);
    HRESULT hr = o_end(dev);
    if (n <= 3 || (n % 500)==0) rlog("EndScene #%ld hr=%08lx", n, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_clear(IDirect3DDevice9 *dev, DWORD count, const D3DRECT *rects, DWORD flags, D3DCOLOR color, float z, DWORD stencil) {
    InterlockedIncrement(&g_r_activity);
    LONG n = InterlockedIncrement(&g_r_clear);
    HRESULT hr = o_clear(dev, count, rects, flags, color, z, stencil);
    if (n <= 20 || (n % 200)==0) rlog("Clear #%ld count=%lu flags=%08lx color=%08lx hr=%08lx", n, count, flags, color, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_vp(IDirect3DDevice9 *dev, const D3DVIEWPORT9 *vp) {
    InterlockedIncrement(&g_r_activity);
    LONG n = InterlockedIncrement(&g_r_vp);
    HRESULT hr = o_vp(dev, vp);
    if (n <= 10 || (n % 200)==0) rlog("SetViewport #%ld vp=(%lu,%lu,%lu,%lu minz=%.3f maxz=%.3f) hr=%08lx caller=%p", n, vp?vp->X:0, vp?vp->Y:0, vp?vp->Width:0, vp?vp->Height:0, vp?vp->MinZ:0.0f, vp?vp->MaxZ:1.0f, (unsigned long)hr, __builtin_return_address(0));
    return hr;
}

static void patch_device(IDirect3DDevice9 *dev, const char *how, HRESULT hr, DWORD devflags, IDirect3D9 *d3d, HWND hwnd, D3DPRESENT_PARAMETERS *pp) {
    if (FAILED(hr) || !dev) { rlog("%s FAILED hr=%08lx", how, (unsigned long)hr); return; }
    void **vt = *(void***)dev;
    rlog("%s OK dev=%p vt=%p", how, dev, vt);
    /* NOTE: patch_dev_extra() used slot indices 83/110, which are actually DrawPrimitiveUP
       and GetPixelShaderConstantF on IDirect3DDevice9Ex (CreateRenderTarget=28,
       CreateOffscreenPlainSurface=36). Disabled until corrected. */
    if (pp) {
        rlog("%s pp: %ux%u fmt=%u count=%u ms=%d swapeffect=%d window=%p windowed=%lu adepth=%d afmt=%d flags=%08lx refresh=%lu interval=%lu",
             how, pp->BackBufferWidth, pp->BackBufferHeight, (unsigned)pp->BackBufferFormat, pp->BackBufferCount,
             pp->MultiSampleType, pp->SwapEffect, pp->hDeviceWindow, pp->Windowed, pp->EnableAutoDepthStencil,
             (unsigned)pp->AutoDepthStencilFormat, pp->Flags, pp->FullScreen_RefreshRateInHz, pp->PresentationInterval);
    }
    if (hwnd) { RECT wr, cr; GetWindowRect(hwnd, &wr); GetClientRect(hwnd, &cr);
        rlog("%s hwnd=%p visible=%d wrect=(%ld,%ld-%ld,%ld) crect=(%ld,%ld-%ld,%ld)", how, hwnd, IsWindowVisible(hwnd), wr.left, wr.top, wr.right, wr.bottom, cr.left, cr.top, cr.right, cr.bottom); }
    if (d3d) {
        D3DADAPTER_IDENTIFIER9 id; memset(&id, 0, sizeof id);
        HRESULT ihr = IDirect3D9_GetAdapterIdentifier(d3d, 0, 0, &id);
        D3DCAPS9 caps; memset(&caps, 0, sizeof caps);
        HRESULT chr = IDirect3D9_GetDeviceCaps(d3d, 0, D3DDEVTYPE_HAL, &caps);
        if (!chr) rlog("%s caps: vs=%x ps=%x maxtex=%lux%lu", how, caps.VertexShaderVersion, caps.PixelShaderVersion, caps.MaxTextureWidth, caps.MaxTextureHeight);
        if (!ihr) rlog("%s adapter: %s drv=%s ver=%04x.%04x.%04x.%04x", how, id.Description, id.Driver, (unsigned)HIWORD(id.DriverVersion.HighPart), (unsigned)LOWORD(id.DriverVersion.HighPart), (unsigned)HIWORD(id.DriverVersion.LowPart), (unsigned)LOWORD(id.DriverVersion.LowPart));
    }
    /* D3D9 device functions are ARM64X/emulation thunks here: inline MinHook patches
       (via MH_CreateHook) corrupt them and crash with 0xC000001D. Swap vtable slots instead. */
    DWORD vold;
    if (!g_present_target && vt[17] && VirtualProtect(&vt[17], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_present = (void*)vt[17]; vt[17] = (void*)&my_present; VirtualProtect(&vt[17], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[17], sizeof(void*)); g_present_target = o_present;
        rlog("vtable-swap Present slot17 orig=%p", o_present);
    }
    if (!g_presentex_target && vt[121] && VirtualProtect(&vt[121], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_presentex = (void*)vt[121]; vt[121] = (void*)&my_presentex; VirtualProtect(&vt[121], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[121], sizeof(void*)); g_presentex_target = o_presentex;
        rlog("vtable-swap PresentEx slot121 orig=%p", o_presentex);
    }
    if (!g_begin_target && vt[41] && VirtualProtect(&vt[41], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_begin = (void*)vt[41]; vt[41] = (void*)&my_begin; VirtualProtect(&vt[41], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[41], sizeof(void*)); g_begin_target = o_begin;
        rlog("vtable-swap BeginScene slot41 orig=%p", o_begin);
    }
    if (!g_end_target && vt[42] && VirtualProtect(&vt[42], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_end = (void*)vt[42]; vt[42] = (void*)&my_end; VirtualProtect(&vt[42], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[42], sizeof(void*)); g_end_target = o_end;
        rlog("vtable-swap EndScene slot42 orig=%p", o_end);
    }
    if (!g_clear_target && vt[43] && VirtualProtect(&vt[43], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_clear = (void*)vt[43]; vt[43] = (void*)&my_clear; VirtualProtect(&vt[43], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[43], sizeof(void*)); g_clear_target = o_clear;
        rlog("vtable-swap Clear slot43 orig=%p", o_clear);
    }
    if (!g_vp_target && vt[47] && VirtualProtect(&vt[47], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) {
        o_vp = (void*)vt[47]; vt[47] = (void*)&my_vp; VirtualProtect(&vt[47], sizeof(void*), vold, &vold);
        FlushInstructionCache(GetCurrentProcess(), &vt[47], sizeof(void*)); g_vp_target = o_vp;
        rlog("vtable-swap SetViewport slot47 orig=%p", o_vp);
    }
    install_extra_hooks(vt);
    g_watch_vt = vt;
}

static HRESULT (WINAPI *o_CreateDeviceEx)(IDirect3D9Ex*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, D3DDISPLAYMODEEX*, IDirect3DDevice9Ex**);
static HRESULT (WINAPI *o_CreateDevice)(IDirect3D9*, UINT, D3DDEVTYPE, HWND, DWORD, D3DPRESENT_PARAMETERS*, IDirect3DDevice9**);
static HRESULT WINAPI my_CreateDeviceEx(IDirect3D9Ex *d3d, UINT adapter, D3DDEVTYPE type, HWND hwnd, DWORD flags, D3DPRESENT_PARAMETERS *pp, D3DDISPLAYMODEEX *mode, IDirect3DDevice9Ex **out) {
    rlog("CreateDeviceEx adapter=%u type=%d hwnd=%p flags=%08lx", adapter, (int)type, hwnd, flags);
    if (pp) { rlog("CreateDeviceEx in-pp: %ux%u fmt=%u count=%u ms=%d msq=%d swapeffect=%d window=%p windowed=%lu adepth=%d afmt=%d flags=%08lx interval=%lu",
        pp->BackBufferWidth, pp->BackBufferHeight, (unsigned)pp->BackBufferFormat, pp->BackBufferCount, pp->MultiSampleType, pp->MultiSampleQuality, pp->SwapEffect, pp->hDeviceWindow, pp->Windowed, pp->EnableAutoDepthStencil, (unsigned)pp->AutoDepthStencilFormat, pp->Flags, pp->PresentationInterval); }
    static int s_override = -1;
    if (s_override < 0) {
        s_override = 0;
        HANDLE hf = CreateFileA("C:\\Windows\\Temp\\fix_device.txt", GENERIC_READ, FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (hf != INVALID_HANDLE_VALUE) {
            char vb[16]; DWORD nr = 0; memset(vb, 0, sizeof vb);
            if (ReadFile(hf, vb, sizeof(vb)-1, &nr, NULL) && nr > 0) { if (vb[0] == '1') s_override = 1; else if (vb[0] == '4') s_override = 4; else if (vb[0] == '5') s_override = 5; }
            CloseHandle(hf);
        }
    }
    rlog("FIXDEV: s_override=%d", s_override);
    if (s_override == 4) { HRESULT hr4 = o_CreateDeviceEx(d3d, adapter, type, hwnd, flags, pp, mode, out); rlog("FIXDEV: mode4(pure) hr=%08lx", (unsigned long)hr4); if (SUCCEEDED(hr4)) patch_device((IDirect3DDevice9*)(out?*out:NULL), "CreateDeviceEx-m4", hr4, flags, (IDirect3D9*)d3d, hwnd, pp); return hr4; }
    if (s_override == 5 && pp) { /* native + fullscreen interval */ D3DPRESENT_PARAMETERS saved2 = *pp; pp->Windowed = 0; pp->hDeviceWindow = NULL; rlog("FIXDEV: mode5 windowed=0 hwnd=NULL");
        HRESULT hr5 = o_CreateDeviceEx(d3d, adapter, type, hwnd, flags, pp, mode, out); rlog("FIXDEV: mode5 retry hr=%08lx", (unsigned long)hr5); *pp = saved2;
        if (SUCCEEDED(hr5)) { patch_device((IDirect3DDevice9*)(out?*out:NULL), "CreateDeviceEx-m5", hr5, flags, (IDirect3D9*)d3d, hwnd, pp); return hr5; } }
    if (s_override == 2 && pp) { /* experiment: MSAA 4x */ }
    if (s_override == 3 && pp) { /* experiment: no MSAA, keep effect */ }
    if (s_override && pp) {
        D3DPRESENT_PARAMETERS saved = *pp;
        pp->hDeviceWindow = hwnd;
        pp->SwapEffect = D3DSWAPEFFECT_DISCARD;
        pp->BackBufferCount = 1;
        pp->PresentationInterval = D3DPRESENT_INTERVAL_IMMEDIATE;
        if (pp->MultiSampleType == 0) pp->MultiSampleType = D3DMULTISAMPLE_NONE;
        rlog("FIXDEV: forcing hwnd=%p swapeffect=%d count=%u interval=%lu", pp->hDeviceWindow, (int)pp->SwapEffect, pp->BackBufferCount, pp->PresentationInterval);
        HRESULT hr2 = o_CreateDeviceEx(d3d, adapter, type, hwnd, flags, pp, mode, out);
        rlog("FIXDEV: retry hr=%08lx", (unsigned long)hr2);
        if (SUCCEEDED(hr2)) { *pp = saved; patch_device((IDirect3DDevice9*)(out?*out:NULL), "CreateDeviceEx-fixed", hr2, flags, (IDirect3D9*)d3d, hwnd, pp); return hr2; }
        *pp = saved;
    }
    if (!s_override && pp) {
        rlog("TRYDEV: hwnd-swap: window=%p hwnd=%p swapeffect 5->1 count 2->1", pp->hDeviceWindow, hwnd);
        D3DPRESENT_PARAMETERS saved = *pp;
        pp->hDeviceWindow = hwnd;
        pp->SwapEffect = D3DSWAPEFFECT_DISCARD;
        pp->BackBufferCount = 1;
        IDirect3DDevice9Ex *tmp = NULL;
        HRESULT hr3 = o_CreateDeviceEx(d3d, adapter, type, hwnd, flags, pp, mode, &tmp);
        rlog("TRYDEV: window styles=%08lx exstyle=%08lx visible=%d", GetWindowLongA(hwnd, GWL_STYLE), GetWindowLongA(hwnd, GWL_EXSTYLE), IsWindowVisible(hwnd));
        rlog("TRYDEV: hwnd-swap retry hr=%08lx tmp=%p", (unsigned long)hr3, tmp);
        *pp = saved;
        if (tmp) { IDirect3DDevice9_Release((IDirect3DDevice9*)tmp); rlog("TRYDEV: released tmp"); }
    }
    HRESULT hr = o_CreateDeviceEx(d3d, adapter, type, hwnd, flags, pp, mode, out);
    patch_device((IDirect3DDevice9*)(out?*out:NULL), "CreateDeviceEx", hr, flags, (IDirect3D9*)d3d, hwnd, pp);
    return hr;
}
static HRESULT WINAPI my_CreateDevice(IDirect3D9 *d3d, UINT adapter, D3DDEVTYPE type, HWND hwnd, DWORD flags, D3DPRESENT_PARAMETERS *pp, IDirect3DDevice9 **out) {
    rlog("CreateDevice adapter=%u type=%d hwnd=%p flags=%08lx", adapter, (int)type, hwnd, flags);
    HRESULT hr = o_CreateDevice(d3d, adapter, type, hwnd, flags, pp, out);
    patch_device(out?*out:NULL, "CreateDevice", hr, flags, d3d, hwnd, pp);
    return hr;
}

// GetDevice (vtable slot 15) returns the D3D9 device associated with a resource
static IDirect3DDevice9* (STDMETHODCALLTYPE *o_getdevice)(IDirect3DResource9*, IDirect3DDevice9**);
static IDirect3DDevice9* STDMETHODCALLTYPE my_getdevice(IDirect3DResource9 *res, IDirect3DDevice9 **out) {
    IDirect3DDevice9 *d = NULL;
    if (o_getdevice) d = o_getdevice(res, out);
    static volatile LONG gd_n = 0;
    LONG n = InterlockedIncrement(&gd_n);
    if (n <= 10) rlog("GetDevice #%ld res=%p -> dev=%p out=%p", n, res, d, out ? *out : NULL);
    return d;
}
static void *g_getdevice_target = NULL;
static void patch_res_vt(IDirect3DResource9 *res, const char *what) {
    if (!res) return;
    void **vt = *(void***)res;
    if (!vt) return;
    DWORD old;
    if (vt[15] != (void*)&my_getdevice && o_getdevice == NULL) {
        if (VirtualProtect(&vt[15], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
            o_getdevice = (void*)vt[15]; vt[15] = (void*)&my_getdevice;
            VirtualProtect(&vt[15], sizeof(void*), old, &old); FlushInstructionCache(GetCurrentProcess(), &vt[15], sizeof(void*));
            rlog("patched GetDevice slot via %s res=%p vt=%p orig=%p", what, res, vt, o_getdevice);
        }
    }
}
typedef HRESULT (STDMETHODCALLTYPE *Crt_t)(IDirect3DDevice9*, UINT, UINT, D3DFORMAT, D3DMULTISAMPLE_TYPE, DWORD, BOOL, IDirect3DSurface9**, HANDLE*);
static Crt_t o_crt = NULL;
static HRESULT STDMETHODCALLTYPE my_crt(IDirect3DDevice9 *dev, UINT w, UINT h, D3DFORMAT fmt, D3DMULTISAMPLE_TYPE ms, DWORD msq, BOOL lockable, IDirect3DSurface9 **out, HANDLE *shared) {
    if (!o_crt) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_rt);
    HRESULT hr = o_crt(dev, w, h, fmt, ms, msq, lockable, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_rt_ok);
        if (n <= 20 || (n % 200) == 0) rlog("CreateRenderTarget #%ld %ux%u fmt=%u ms=%d q=%lu lock=%d -> hr=%08lx surf=%p", n, w, h, (unsigned)fmt, (int)ms, msq, lockable, (unsigned long)hr, out ? *out : NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_rt_fail);
        if (f <= 30) rlog("CreateRenderTarget FAIL #%ld %ux%u fmt=%u ms=%d q=%lu lock=%d -> hr=%08lx", n, w, h, (unsigned)fmt, (int)ms, msq, lockable, (unsigned long)hr);
    }
    if (SUCCEEDED(hr) && out && *out) patch_res_vt((IDirect3DResource9*)*out, "RT");
    return hr;
}
// CreateOffscreenPlainSurface (slot 110): (dev, Width, Height, Format, Pool, ppSurface, pSharedHandle)
typedef HRESULT (STDMETHODCALLTYPE *Cops_t)(IDirect3DDevice9*, UINT, UINT, D3DFORMAT, D3DPOOL, IDirect3DSurface9**, HANDLE*);
static Cops_t o_cops = NULL;
static HRESULT STDMETHODCALLTYPE my_cops(IDirect3DDevice9 *dev, UINT w, UINT h, D3DFORMAT fmt, D3DPOOL pool, IDirect3DSurface9 **out, HANDLE *shared) {
    if (!o_cops) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_ops);
    HRESULT hr = o_cops(dev, w, h, fmt, pool, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_ops_ok);
        if (n <= 20 || (n % 200) == 0) rlog("CreateOffscreenPlainSurface #%ld %ux%u fmt=%u pool=%d -> hr=%08lx surf=%p", n, w, h, (unsigned)fmt, (int)pool, (unsigned long)hr, out ? *out : NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_ops_fail);
        if (f <= 30) rlog("CreateOffscreenPlainSurface FAIL #%ld %ux%u fmt=%u pool=%d -> hr=%08lx", n, w, h, (unsigned)fmt, (int)pool, (unsigned long)hr);
    }
    if (SUCCEEDED(hr) && out && *out) patch_res_vt((IDirect3DResource9*)*out, "OPS");
    return hr;
}
static void patch_dev_extra(IDirect3DDevice9 *dev) {
    void **vt = *(void***)dev;
    DWORD old;
    if (vt[83] && o_crt == NULL && VirtualProtect(&vt[83], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        o_crt = (Crt_t)vt[83]; vt[83] = (void*)&my_crt;
        VirtualProtect(&vt[83], sizeof(void*), old, &old); rlog("patched CreateRenderTarget slot 83");
    }
    if (vt[110] && o_cops == NULL && VirtualProtect(&vt[110], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        o_cops = (Cops_t)vt[110]; vt[110] = (void*)&my_cops;
        VirtualProtect(&vt[110], sizeof(void*), old, &old); rlog("patched CreateOffscreenPlainSurface slot 110");
    }
}
static void patch_d3d(IDirect3D9Ex *d3d) {
    void **vt = *(void***)d3d;
    DWORD old;
    if (vt[20] != (void*)&my_CreateDeviceEx && VirtualProtect(&vt[20], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        o_CreateDeviceEx = (void*)vt[20]; vt[20] = (void*)&my_CreateDeviceEx;
        VirtualProtect(&vt[20], sizeof(void*), old, &old); FlushInstructionCache(GetCurrentProcess(), &vt[20], sizeof(void*));
        rlog("patched CreateDeviceEx slot");
    }
    if (vt[16] != (void*)&my_CreateDevice && VirtualProtect(&vt[16], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
        o_CreateDevice = (void*)vt[16]; vt[16] = (void*)&my_CreateDevice;
        VirtualProtect(&vt[16], sizeof(void*), old, &old); FlushInstructionCache(GetCurrentProcess(), &vt[16], sizeof(void*));
        rlog("patched CreateDevice slot");
    }
}

// ---- extended pipeline diagnostics (v21) ----
static HRESULT (WINAPI *o_reset)(IDirect3DDevice9*, D3DPRESENT_PARAMETERS*);
static HRESULT (WINAPI *o_setrs)(IDirect3DDevice9*, D3DRENDERSTATETYPE, DWORD);
static HRESULT (WINAPI *o_settex)(IDirect3DDevice9*, DWORD, IDirect3DBaseTexture9*);
static HRESULT (WINAPI *o_setvs)(IDirect3DDevice9*, IDirect3DVertexShader9*);
static HRESULT (WINAPI *o_setps)(IDirect3DDevice9*, IDirect3DPixelShader9*);
static HRESULT (WINAPI *o_setfvf)(IDirect3DDevice9*, DWORD);
static HRESULT (WINAPI *o_setdecl)(IDirect3DDevice9*, IDirect3DVertexDeclaration9*);
static HRESULT (WINAPI *o_setstream)(IDirect3DDevice9*, UINT, IDirect3DVertexBuffer9*, UINT, UINT);
static HRESULT (WINAPI *o_setidx)(IDirect3DDevice9*, IDirect3DIndexBuffer9*);
static HRESULT (WINAPI *o_setrt)(IDirect3DDevice9*, DWORD, IDirect3DSurface9*);
static HRESULT (WINAPI *o_setzs)(IDirect3DDevice9*, IDirect3DSurface9*);
static HRESULT (WINAPI *o_settr)(IDirect3DDevice9*, D3DTRANSFORMSTATETYPE, const D3DMATRIX*);
static HRESULT (WINAPI *o_setscissor)(IDirect3DDevice9*, const RECT*);

static HRESULT (WINAPI *o_draw)(IDirect3DDevice9*, D3DPRIMITIVETYPE, UINT, UINT);
static HRESULT (WINAPI *o_drawi)(IDirect3DDevice9*, D3DPRIMITIVETYPE, INT, UINT, UINT, UINT, UINT);
static HRESULT (WINAPI *o_drawup)(IDirect3DDevice9*, D3DPRIMITIVETYPE, UINT, const void*, UINT);
static HRESULT (WINAPI *o_drawiup)(IDirect3DDevice9*, D3DPRIMITIVETYPE, UINT, UINT, UINT, const void*, D3DFORMAT, const void*, UINT);

static HRESULT (WINAPI *o_ctex)(IDirect3DDevice9*, UINT, UINT, UINT, DWORD, D3DFORMAT, D3DPOOL, IDirect3DTexture9**, HANDLE*);
static HRESULT (WINAPI *o_vb)(IDirect3DDevice9*, UINT, DWORD, DWORD, D3DPOOL, IDirect3DVertexBuffer9**, HANDLE*);
static HRESULT (WINAPI *o_ib)(IDirect3DDevice9*, UINT, DWORD, D3DFORMAT, D3DPOOL, IDirect3DIndexBuffer9**, HANDLE*);
static HRESULT (WINAPI *o_zs)(IDirect3DDevice9*, UINT, UINT, D3DFORMAT, D3DMULTISAMPLE_TYPE, DWORD, BOOL, IDirect3DSurface9**, HANDLE*);
static HRESULT (WINAPI *o_vs)(IDirect3DDevice9*, const DWORD*, IDirect3DVertexShader9**);
static HRESULT (WINAPI *o_ps)(IDirect3DDevice9*, const DWORD*, IDirect3DPixelShader9**);
static HRESULT (WINAPI *o_vdecl)(IDirect3DDevice9*, const D3DVERTEXELEMENT9*, IDirect3DVertexDeclaration9**);

static HRESULT WINAPI my_reset(IDirect3DDevice9 *dev, D3DPRESENT_PARAMETERS *pp) {
    if (!o_reset) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_reset);
    rlog("Reset #%ld dev=%p pp=%p", n, dev, pp);
    if (pp) rlog("Reset pp in: %ux%u fmt=%u count=%u ms=%d effect=%d window=%p windowed=%lu interval=%lu",
        pp->BackBufferWidth, pp->BackBufferHeight, (unsigned)pp->BackBufferFormat, pp->BackBufferCount,
        (int)pp->MultiSampleType, (int)pp->SwapEffect, pp->hDeviceWindow, pp->Windowed, pp->PresentationInterval);
    HRESULT hr = o_reset(dev, pp);
    rlog("Reset #%ld hr=%08lx", n, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setrs(IDirect3DDevice9 *dev, D3DRENDERSTATETYPE st, DWORD val) {
    if (!o_setrs) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setrs);
    HRESULT hr = o_setrs(dev, st, val);
    if (FAILED(hr)) {
        InterlockedIncrement(&g_x_setrs_fail);
        if (n <= 100000) rlog("SetRenderState FAIL #%ld state=%d val=%08lx hr=%08lx", n, (int)st, val, (unsigned long)hr);
    }
    if ((unsigned)st < 256 && InterlockedExchange(&g_rs_seen[(unsigned)st], 1) == 0)
        rlog("RS first state=%d val=%08lx hr=%08lx", (int)st, val, (unsigned long)hr);
    else if (n <= 10 || (n % 10000) == 0)
        rlog("SetRenderState #%ld state=%d val=%08lx hr=%08lx", n, (int)st, val, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_settex(IDirect3DDevice9 *dev, DWORD stage, IDirect3DBaseTexture9 *tex) {
    if (!o_settex) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_settex);
    if (tex) InterlockedIncrement(&g_x_settex_nz);
    HRESULT hr = o_settex(dev, stage, tex);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_settex_fail);
        if (n <= 100000) rlog("SetTexture FAIL #%ld stage=%lu tex=%p hr=%08lx", n, stage, tex, (unsigned long)hr); }
    if (n <= 15 || (n % 10000) == 0 || (tex && n <= 30 && ((n % 3) == 0)))
        rlog("SetTexture #%ld stage=%lu tex=%p hr=%08lx", n, stage, tex, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setvs(IDirect3DDevice9 *dev, IDirect3DVertexShader9 *s) {
    if (!o_setvs) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setvs); if (s) InterlockedIncrement(&g_x_setvs_nz);
    HRESULT hr = o_setvs(dev, s);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setvs_fail);
        if (n <= 100000) rlog("SetVertexShader FAIL #%ld shader=%p hr=%08lx", n, s, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetVertexShader #%ld shader=%p hr=%08lx", n, s, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setps(IDirect3DDevice9 *dev, IDirect3DPixelShader9 *s) {
    if (!o_setps) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setps); if (s) InterlockedIncrement(&g_x_setps_nz);
    HRESULT hr = o_setps(dev, s);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setps_fail);
        if (n <= 100000) rlog("SetPixelShader FAIL #%ld shader=%p hr=%08lx", n, s, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetPixelShader #%ld shader=%p hr=%08lx", n, s, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setfvf(IDirect3DDevice9 *dev, DWORD fvf) {
    if (!o_setfvf) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setfvf); if (fvf) InterlockedIncrement(&g_x_setfvf_nz);
    HRESULT hr = o_setfvf(dev, fvf);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setfvf_fail);
        if (n <= 100000) rlog("SetFVF FAIL #%ld fvf=%08lx hr=%08lx", n, fvf, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetFVF #%ld fvf=%08lx hr=%08lx", n, fvf, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setdecl(IDirect3DDevice9 *dev, IDirect3DVertexDeclaration9 *d) {
    if (!o_setdecl) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setdecl); if (d) InterlockedIncrement(&g_x_setdecl_nz);
    HRESULT hr = o_setdecl(dev, d);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setdecl_fail);
        if (n <= 100000) rlog("SetVertexDeclaration FAIL #%ld decl=%p hr=%08lx", n, d, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetVertexDeclaration #%ld decl=%p hr=%08lx", n, d, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setstream(IDirect3DDevice9 *dev, UINT stream, IDirect3DVertexBuffer9 *vb, UINT off, UINT stride) {
    if (!o_setstream) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setstream); if (vb) InterlockedIncrement(&g_x_setstream_nz);
    HRESULT hr = o_setstream(dev, stream, vb, off, stride);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setstream_fail);
        if (n <= 100000) rlog("SetStreamSource FAIL #%ld stream=%u vb=%p off=%u stride=%u hr=%08lx", n, stream, vb, off, stride, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetStreamSource #%ld stream=%u vb=%p off=%u stride=%u hr=%08lx", n, stream, vb, off, stride, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setidx(IDirect3DDevice9 *dev, IDirect3DIndexBuffer9 *ib) {
    if (!o_setidx) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setidx); if (ib) InterlockedIncrement(&g_x_setidx_nz);
    HRESULT hr = o_setidx(dev, ib);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setidx_fail);
        if (n <= 100000) rlog("SetIndices FAIL #%ld ib=%p hr=%08lx", n, ib, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetIndices #%ld ib=%p hr=%08lx", n, ib, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setrt(IDirect3DDevice9 *dev, DWORD index, IDirect3DSurface9 *surf) {
    if (!o_setrt) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setrt); if (surf) InterlockedIncrement(&g_x_setrt_nz);
    HRESULT hr = o_setrt(dev, index, surf);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setrt_fail);
        if (n <= 100000) rlog("SetRenderTarget FAIL #%ld idx=%lu surf=%p hr=%08lx", n, index, surf, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetRenderTarget #%ld idx=%lu surf=%p hr=%08lx", n, index, surf, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setzs(IDirect3DDevice9 *dev, IDirect3DSurface9 *surf) {
    if (!o_setzs) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setzs); if (surf) InterlockedIncrement(&g_x_setzs_nz);
    HRESULT hr = o_setzs(dev, surf);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setzs_fail);
        if (n <= 100000) rlog("SetDepthStencilSurface FAIL #%ld surf=%p hr=%08lx", n, surf, (unsigned long)hr); }
    if (n <= 15 || (n % 5000) == 0) rlog("SetDepthStencilSurface #%ld surf=%p hr=%08lx", n, surf, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_settr(IDirect3DDevice9 *dev, D3DTRANSFORMSTATETYPE st, const D3DMATRIX *m) {
    if (!o_settr) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_settr);
    HRESULT hr = o_settr(dev, st, m);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_settr_fail);
        if (n <= 100000) rlog("SetTransform FAIL #%ld state=%d hr=%08lx", n, (int)st, (unsigned long)hr); }
    if (n <= 10 || (n % 5000) == 0) rlog("SetTransform #%ld state=%d m=%p hr=%08lx", n, (int)st, m, (unsigned long)hr);
    return hr;
}
static HRESULT WINAPI my_setscissor(IDirect3DDevice9 *dev, const RECT *r) {
    if (!o_setscissor) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_setscissor);
    HRESULT hr = o_setscissor(dev, r);
    if (FAILED(hr)) { InterlockedIncrement(&g_x_setscissor_fail);
        if (n <= 100000) rlog("SetScissorRect FAIL #%ld hr=%08lx", n, (unsigned long)hr); }
    if (n <= 10 || (n % 5000) == 0) rlog("SetScissorRect #%ld r=(%ld,%ld-%ld,%ld) hr=%08lx", n, r?r->left:0, r?r->top:0, r?r->right:0, r?r->bottom:0, (unsigned long)hr);
    return hr;
}

static HRESULT WINAPI my_draw(IDirect3DDevice9 *dev, D3DPRIMITIVETYPE pt, UINT sv, UINT pc) {
    if (!o_draw) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_draw);
    HRESULT hr = o_draw(dev, pt, sv, pc);
    if (FAILED(hr)) {
        LONG f = InterlockedIncrement(&g_x_drawfail);
        if (f <= 30) rlog("DrawPrimitive FAIL #%ld type=%d start=%u count=%u hr=%08lx", n, (int)pt, sv, pc, (unsigned long)hr);
    } else if (n <= 12 || (n % 5000) == 0) {
        rlog("DrawPrimitive #%ld type=%d start=%u count=%u hr=%08lx", n, (int)pt, sv, pc, (unsigned long)hr);
    }
    if (n <= 12 || (n % 1000) == 0) rlog_stack("DrawPrimitive", n);
    return hr;
}
static int ui_stack_hit(void *fr, USHORT nf, uintptr_t tb);
static HRESULT WINAPI my_drawi(IDirect3DDevice9 *dev, D3DPRIMITIVETYPE pt, INT base, UINT minv, UINT numv, UINT sidx, UINT pc) {
    if (!o_drawi) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_drawi);
    HRESULT hr = o_drawi(dev, pt, base, minv, numv, sidx, pc);
    if (FAILED(hr)) {
        LONG f = InterlockedIncrement(&g_x_drawfail);
        if (f <= 30) rlog("DrawIndexedPrimitive FAIL #%ld type=%d base=%d minv=%u numv=%u start=%u count=%u hr=%08lx", n, (int)pt, base, minv, numv, sidx, pc, (unsigned long)hr);
    } else if (n <= 12 || (n % 5000) == 0) {
        rlog("DrawIndexedPrimitive #%ld type=%d base=%d minv=%u numv=%u start=%u count=%u hr=%08lx", n, (int)pt, base, minv, numv, sidx, pc, (unsigned long)hr);
    }
    if (n <= 12 || (n % 1000) == 0) rlog_stack("DrawIndexedPrimitive", n);
    {
        void *fr[24]; USHORT nf = CaptureStackBackTrace(1, 24, fr, NULL);
        uintptr_t tb = (uintptr_t)GetModuleHandleA("Top-Kart.dll");
        if (ui_stack_hit(fr, nf, tb)) {
            static volatile LONG ui_di_dbg = 0;
            LONG dn = InterlockedIncrement(&ui_di_dbg);
            if (dn <= 60 || (dn % 500) == 0) {
                IDirect3DBaseTexture9 *tx = NULL, *tx1 = NULL;
                IDirect3DVertexDeclaration9 *vd = NULL;
                IDirect3DVertexShader9 *vs = NULL; IDirect3DPixelShader9 *ps = NULL;
                IDirect3DVertexBuffer9 *vb = NULL; IDirect3DIndexBuffer9 *ib = NULL;
                UINT off = 0, stride = 0; DWORD fvf = 0;
                D3DVIEWPORT9 vp = {0}; RECT sc = {0};
                D3DMATRIX w={0}, v={0}, p={0};
                DWORD r7=0xffffffff,r8=0xffffffff,r15=0xffffffff,r19=0xffffffff,r20=0xffffffff,
                      r22=0xffffffff,r23=0xffffffff,r24=0xffffffff,r25=0xffffffff,r146=0xffffffff,
                      r168=0xffffffff,r174=0xffffffff, t1=0xffffffff,t2=0xffffffff,t3=0xffffffff,
                      t4=0xffffffff,t5=0xffffffff,t6=0xffffffff;
                int hasvp=0, hassc=0;
                if (dev && dev->lpVtbl) {
                    dev->lpVtbl->GetTexture(dev, 0, &tx);
                    dev->lpVtbl->GetTexture(dev, 1, &tx1);
                    dev->lpVtbl->GetVertexDeclaration(dev, &vd);
                    dev->lpVtbl->GetVertexShader(dev, &vs);
                    dev->lpVtbl->GetPixelShader(dev, &ps);
                    dev->lpVtbl->GetStreamSource(dev, 0, &vb, &off, &stride);
                    dev->lpVtbl->GetIndices(dev, &ib);
                    dev->lpVtbl->GetFVF(dev, &fvf);
#define GRS(x,y) dev->lpVtbl->GetRenderState(dev, x, &y)
                    GRS(D3DRS_ZENABLE,r7); GRS(D3DRS_ZWRITEENABLE,r8); GRS(D3DRS_ALPHABLENDENABLE,r15);
                    GRS(D3DRS_SRCBLEND,r19); GRS(D3DRS_DESTBLEND,r20); GRS(D3DRS_CULLMODE,r22);
                    GRS(D3DRS_ZFUNC,r23); GRS(D3DRS_ALPHATESTENABLE,r25); GRS(D3DRS_CLIPPING,r146);
                    GRS(D3DRS_COLORWRITEENABLE,r168); GRS(D3DRS_SCISSORTESTENABLE,r174);
#define GTS(x,y) dev->lpVtbl->GetTextureStageState(dev, 0, x, &y)
                    GTS(D3DTSS_COLOROP,t1); GTS(D3DTSS_COLORARG1,t2); GTS(D3DTSS_COLORARG2,t3);
                    GTS(D3DTSS_ALPHAOP,t4); GTS(D3DTSS_ALPHAARG1,t5); GTS(D3DTSS_ALPHAARG2,t6);
                    hasvp = SUCCEEDED(dev->lpVtbl->GetViewport(dev,&vp));
                    hassc = SUCCEEDED(dev->lpVtbl->GetScissorRect(dev,&sc));
                    dev->lpVtbl->GetTransform(dev, D3DTS_WORLD, &w);
                    dev->lpVtbl->GetTransform(dev, D3DTS_VIEW, &v);
                    dev->lpVtbl->GetTransform(dev, D3DTS_PROJECTION, &p);
                    if(tx) tx->lpVtbl->Release(tx); if(tx1) tx1->lpVtbl->Release(tx1);
                    if(vd) vd->lpVtbl->Release(vd); if(vs) vs->lpVtbl->Release(vs); if(ps) ps->lpVtbl->Release(ps);
                    if(vb) vb->lpVtbl->Release(vb); if(ib) ib->lpVtbl->Release(ib);
                }
                rlog("UIDI #%ld n=%ld ui=%d args(type=%d base=%d minv=%u numv=%u sidx=%u pc=%u) hr=%08lx tex=%p/%p vb=%p@%u s=%u ib=%p vd=%p vs=%p ps=%p fvf=%x rs[z=%lx zw=%lx ab=%lx src=%lx dst=%lx cull=%lx zfn=%lx at=%lx clip=%lx cw=%lx scis=%lx] ts[%lx,%lx,%lx/%lx,%lx,%lx] vp=%ld,%ld-%lu,%lu sc=%ld,%ld-%ld,%ld W=%.3g,%.3g,%.3g,%.3g V=%.3g,%.3g,%.3g,%.3g P=%.3g,%.3g,%.3g,%.3g",
                     dn,n,ui_stack_hit(fr,nf,tb),(int)pt,base,minv,numv,sidx,pc,(unsigned long)hr,tx,tx1,vb,off,stride,ib,vd,vs,ps,fvf,
                     (unsigned long)r7,(unsigned long)r8,(unsigned long)r15,(unsigned long)r19,(unsigned long)r20,(unsigned long)r22,(unsigned long)r23,(unsigned long)r25,(unsigned long)r146,(unsigned long)r168,(unsigned long)r174,
                     (unsigned long)t1,(unsigned long)t2,(unsigned long)t3,(unsigned long)t4,(unsigned long)t5,(unsigned long)t6,
                     hasvp?vp.X:0,hasvp?vp.Y:0,hasvp?vp.Width:0,hasvp?vp.Height:0,hassc?sc.left:0,hassc?sc.top:0,hassc?sc.right:0,hassc?sc.bottom:0,
                     w._11,w._22,w._33,w._41,v._11,v._22,v._43,v._41,p._11,p._22,p._33,p._41);
                if (dn <= 8 || (dn % 500) == 0) rlog_stack("UIDI", dn);
            }
        }
    }
    return hr;
}
static volatile LONG g_ui_drawup_dbg = 0;
static int ui_stack_hit(void *fr, USHORT nf, uintptr_t tb) {
    for (USHORT i = 1; i < nf; i++) {
        uintptr_t a = (uintptr_t)((void **)fr)[i];
        if (tb && a >= tb && a < tb + 0x04000000ULL) {
            uintptr_t off = a - tb;
            if (off >= 0x12a0000ULL && off < 0x12d0000ULL) return 1;
        }
    }
    return 0;
}
static HRESULT WINAPI my_drawup(IDirect3DDevice9 *dev, D3DPRIMITIVETYPE pt, UINT pc, const void *v, UINT stride) {
    if (!o_drawup) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_drawup);
    HRESULT hr = o_drawup(dev, pt, pc, v, stride);
    {
        void *fr[16]; USHORT nf = CaptureStackBackTrace(1, 16, fr, NULL);
        uintptr_t tb = (uintptr_t)GetModuleHandleA("Top-Kart.dll");
        if (ui_stack_hit(fr, nf, tb)) {
            LONG dn = InterlockedIncrement(&g_ui_drawup_dbg);
            if (dn <= 48) {
                char hex[520]; int ho = 0; hex[0] = 0;
                const unsigned char *bp = (const unsigned char *)v;
                unsigned int bytes = stride * (pt == D3DPT_TRIANGLESTRIP || pt == D3DPT_TRIANGLEFAN ? pc + 2 : pc * 3);
                if (bytes > 128) bytes = 128;
                if (bp) for (unsigned int i = 0; i < bytes && ho < (int)sizeof(hex) - 5; i++)
                    ho += snprintf(hex + ho, sizeof(hex) - ho, "%02x", bp[i]);
                IDirect3DBaseTexture9 *tx = NULL;
                DWORD rs7 = 0, rs15 = 0, rs19 = 0, rs20 = 0, rs24 = 0, rs25 = 0;
                if (dev && dev->lpVtbl) {
                    dev->lpVtbl->GetTexture(dev, 0, &tx);
                    dev->lpVtbl->GetRenderState(dev, D3DRS_ZENABLE, &rs7);
                    dev->lpVtbl->GetRenderState(dev, D3DRS_ALPHABLENDENABLE, &rs15);
                    dev->lpVtbl->GetRenderState(dev, D3DRS_SRCBLEND, &rs19);
                    dev->lpVtbl->GetRenderState(dev, D3DRS_DESTBLEND, &rs20);
                    dev->lpVtbl->GetRenderState(dev, D3DRS_ALPHATESTENABLE, &rs25);
                }
                rlog("UIDRAWUP #%ld type=%d count=%u vb=%p stride=%u hr=%08lx tex=%p rs(z=%lu ab=%lu src=%lu dst=%lu at=%lu) hex=%s",
                     dn, (int)pt, pc, v, stride, (unsigned long)hr, tx, (unsigned long)rs7, (unsigned long)rs15,
                     (unsigned long)rs19, (unsigned long)rs20, (unsigned long)rs25, hex);
                if (dn <= 8) rlog_stack("UIDRAWUP", n);
            }
        }
    }
    if (FAILED(hr)) {
        LONG f = InterlockedIncrement(&g_x_drawfail);
        if (f <= 30) rlog("DrawPrimitiveUP FAIL #%ld type=%d count=%u vb=%p stride=%u hr=%08lx", n, (int)pt, pc, v, stride, (unsigned long)hr);
    } else if (n <= 12 || (n % 5000) == 0) {
        rlog("DrawPrimitiveUP #%ld type=%d count=%u vb=%p stride=%u hr=%08lx", n, (int)pt, pc, v, stride, (unsigned long)hr);
    }
    if (n <= 12 || (n % 1000) == 0) rlog_stack("DrawPrimitiveUP", n);
    return hr;
}
static HRESULT WINAPI my_drawiup(IDirect3DDevice9 *dev, D3DPRIMITIVETYPE pt, UINT minv, UINT numv, UINT pc, const void *idx, D3DFORMAT ifmt, const void *v, UINT stride) {
    if (!o_drawiup) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_drawiup);
    HRESULT hr = o_drawiup(dev, pt, minv, numv, pc, idx, ifmt, v, stride);
    if (FAILED(hr)) {
        LONG f = InterlockedIncrement(&g_x_drawfail);
        if (f <= 30) rlog("DrawIndexedPrimitiveUP FAIL #%ld type=%d minv=%u numv=%u count=%u ib=%p ifmt=%u vb=%p stride=%u hr=%08lx", n, (int)pt, minv, numv, pc, idx, (unsigned)ifmt, v, stride, (unsigned long)hr);
    } else if (n <= 12 || (n % 5000) == 0) {
        rlog("DrawIndexedPrimitiveUP #%ld type=%d minv=%u numv=%u count=%u ib=%p ifmt=%u vb=%p stride=%u hr=%08lx", n, (int)pt, minv, numv, pc, idx, (unsigned)ifmt, v, stride, (unsigned long)hr);
    }
    if (n <= 12 || (n % 1000) == 0) rlog_stack("DrawIndexedPrimitiveUP", n);
    return hr;
}

static HRESULT WINAPI my_ctex(IDirect3DDevice9 *dev, UINT w, UINT h, UINT lv, DWORD usage, D3DFORMAT fmt, D3DPOOL pool, IDirect3DTexture9 **out, HANDLE *shared) {
    if (!o_ctex) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_ctex);
    HRESULT hr = o_ctex(dev, w, h, lv, usage, fmt, pool, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_ctex_ok);
        if (n <= 20 || (n % 1000) == 0) rlog("CreateTexture #%ld %ux%u lv=%u usage=%08lx fmt=%u pool=%d -> hr=0 tex=%p", n, w, h, lv, usage, (unsigned)fmt, (int)pool, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_ctex_fail);
        if (f <= 30) rlog("CreateTexture FAIL #%ld %ux%u lv=%u usage=%08lx fmt=%u pool=%d -> hr=%08lx", n, w, h, lv, usage, (unsigned)fmt, (int)pool, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_vb(IDirect3DDevice9 *dev, UINT len, DWORD usage, DWORD fvf, D3DPOOL pool, IDirect3DVertexBuffer9 **out, HANDLE *shared) {
    if (!o_vb) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_vb);
    HRESULT hr = o_vb(dev, len, usage, fvf, pool, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_vb_ok);
        if (n <= 20 || (n % 500) == 0) rlog("CreateVertexBuffer #%ld len=%u usage=%08lx fvf=%08lx pool=%d -> hr=0 vb=%p", n, len, usage, fvf, (int)pool, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_vb_fail);
        if (f <= 30) rlog("CreateVertexBuffer FAIL #%ld len=%u usage=%08lx fvf=%08lx pool=%d -> hr=%08lx", n, len, usage, fvf, (int)pool, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_ib(IDirect3DDevice9 *dev, UINT len, DWORD usage, D3DFORMAT fmt, D3DPOOL pool, IDirect3DIndexBuffer9 **out, HANDLE *shared) {
    if (!o_ib) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_ib);
    HRESULT hr = o_ib(dev, len, usage, fmt, pool, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_ib_ok);
        if (n <= 20 || (n % 500) == 0) rlog("CreateIndexBuffer #%ld len=%u usage=%08lx fmt=%u pool=%d -> hr=0 ib=%p", n, len, usage, (unsigned)fmt, (int)pool, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_ib_fail);
        if (f <= 30) rlog("CreateIndexBuffer FAIL #%ld len=%u usage=%08lx fmt=%u pool=%d -> hr=%08lx", n, len, usage, (unsigned)fmt, (int)pool, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_zs(IDirect3DDevice9 *dev, UINT w, UINT h, D3DFORMAT fmt, D3DMULTISAMPLE_TYPE ms, DWORD msq, BOOL discard, IDirect3DSurface9 **out, HANDLE *shared) {
    if (!o_zs) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_zs);
    HRESULT hr = o_zs(dev, w, h, fmt, ms, msq, discard, out, shared);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_zs_ok);
        if (n <= 20 || (n % 200) == 0) rlog("CreateDepthStencilSurface #%ld %ux%u fmt=%u ms=%d q=%lu discard=%d -> hr=0 surf=%p", n, w, h, (unsigned)fmt, (int)ms, msq, discard, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_zs_fail);
        if (f <= 30) rlog("CreateDepthStencilSurface FAIL #%ld %ux%u fmt=%u ms=%d q=%lu discard=%d -> hr=%08lx", n, w, h, (unsigned)fmt, (int)ms, msq, discard, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_vs(IDirect3DDevice9 *dev, const DWORD *fn, IDirect3DVertexShader9 **out) {
    if (!o_vs) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_vs);
    HRESULT hr = o_vs(dev, fn, out);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_vs_ok);
        if (n <= 20 || (n % 500) == 0) rlog("CreateVertexShader #%ld code=%p first=%08lx -> hr=0 shader=%p", n, fn, fn?fn[0]:0, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_vs_fail);
        if (f <= 30) rlog("CreateVertexShader FAIL #%ld code=%p first=%08lx -> hr=%08lx", n, fn, fn?fn[0]:0, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_ps(IDirect3DDevice9 *dev, const DWORD *fn, IDirect3DPixelShader9 **out) {
    if (!o_ps) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_ps);
    HRESULT hr = o_ps(dev, fn, out);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_ps_ok);
        if (n <= 20 || (n % 500) == 0) rlog("CreatePixelShader #%ld code=%p first=%08lx -> hr=0 shader=%p", n, fn, fn?fn[0]:0, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_ps_fail);
        if (f <= 30) rlog("CreatePixelShader FAIL #%ld code=%p first=%08lx -> hr=%08lx", n, fn, fn?fn[0]:0, (unsigned long)hr);
    }
    return hr;
}
static HRESULT WINAPI my_vdecl(IDirect3DDevice9 *dev, const D3DVERTEXELEMENT9 *elems, IDirect3DVertexDeclaration9 **out) {
    if (!o_vdecl) return E_FAIL;
    LONG n = InterlockedIncrement(&g_x_vdecl);
    HRESULT hr = o_vdecl(dev, elems, out);
    if (SUCCEEDED(hr)) {
        InterlockedIncrement(&g_x_vdecl_ok);
        if (n <= 20 || (n % 500) == 0) rlog("CreateVertexDeclaration #%ld elems=%p -> hr=0 decl=%p", n, elems, out?*out:NULL);
    } else {
        LONG f = InterlockedIncrement(&g_x_vdecl_fail);
        if (f <= 30) rlog("CreateVertexDeclaration FAIL #%ld elems=%p -> hr=%08lx", n, elems, (unsigned long)hr);
    }
    return hr;
}

static void install_extra_hooks(void **vt) {
#define INSTALL_SLOT(slot, hookfn, origvar, name) do { \
    if (!(origvar) && vt[(slot)]) { \
        void *was = vt[(slot)]; DWORD vold; \
        if (VirtualProtect(&vt[(slot)], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) { \
            (origvar) = (void*)was; vt[(slot)] = (void*)&(hookfn); \
            DWORD vdummy; VirtualProtect(&vt[(slot)], sizeof(void*), vold, &vdummy); \
            FlushInstructionCache(GetCurrentProcess(), &vt[(slot)], sizeof(void*)); \
            rlog("vtable-swap " name " slot%d orig=%p", (slot), was); \
        } \
    } \
} while (0)
    INSTALL_SLOT(16, my_reset, o_reset, "Reset");
    INSTALL_SLOT(23, my_ctex, o_ctex, "CreateTexture");
    INSTALL_SLOT(26, my_vb, o_vb, "CreateVertexBuffer");
    INSTALL_SLOT(27, my_ib, o_ib, "CreateIndexBuffer");
    INSTALL_SLOT(28, my_crt, o_crt, "CreateRenderTarget");
    INSTALL_SLOT(29, my_zs, o_zs, "CreateDepthStencilSurface");
    INSTALL_SLOT(36, my_cops, o_cops, "CreateOffscreenPlainSurface");
    INSTALL_SLOT(37, my_setrt, o_setrt, "SetRenderTarget");
    INSTALL_SLOT(39, my_setzs, o_setzs, "SetDepthStencilSurface");
    INSTALL_SLOT(44, my_settr, o_settr, "SetTransform");
    INSTALL_SLOT(57, my_setrs, o_setrs, "SetRenderState");
    INSTALL_SLOT(65, my_settex, o_settex, "SetTexture");
    INSTALL_SLOT(75, my_setscissor, o_setscissor, "SetScissorRect");
    INSTALL_SLOT(81, my_draw, o_draw, "DrawPrimitive");
    INSTALL_SLOT(82, my_drawi, o_drawi, "DrawIndexedPrimitive");
    INSTALL_SLOT(83, my_drawup, o_drawup, "DrawPrimitiveUP");
    INSTALL_SLOT(84, my_drawiup, o_drawiup, "DrawIndexedPrimitiveUP");
    INSTALL_SLOT(86, my_vdecl, o_vdecl, "CreateVertexDeclaration");
    INSTALL_SLOT(87, my_setdecl, o_setdecl, "SetVertexDeclaration");
    INSTALL_SLOT(89, my_setfvf, o_setfvf, "SetFVF");
    INSTALL_SLOT(91, my_vs, o_vs, "CreateVertexShader");
    INSTALL_SLOT(92, my_setvs, o_setvs, "SetVertexShader");
    INSTALL_SLOT(100, my_setstream, o_setstream, "SetStreamSource");
    INSTALL_SLOT(104, my_setidx, o_setidx, "SetIndices");
    INSTALL_SLOT(106, my_ps, o_ps, "CreatePixelShader");
    INSTALL_SLOT(107, my_setps, o_setps, "SetPixelShader");
#undef INSTALL_SLOT
}

static void ensure_device_patches(void) {
    void **vt = g_watch_vt;
    if (!vt) return;
    LONG restored = 0;
#define ENSURE_SLOT(slot, hookfn, origvar, name) do { \
    if ((origvar) && vt[(slot)] != (void*)&(hookfn)) { \
        void *was = vt[(slot)]; DWORD vold; \
        if (VirtualProtect(&vt[(slot)], sizeof(void*), PAGE_EXECUTE_READWRITE, &vold)) { \
            vt[(slot)] = (void*)&(hookfn); \
            DWORD vdummy; VirtualProtect(&vt[(slot)], sizeof(void*), vold, &vdummy); \
            FlushInstructionCache(GetCurrentProcess(), &vt[(slot)], sizeof(void*)); \
            LONG nr = InterlockedIncrement(&g_x_repatched); \
            if (nr <= 40 || (nr % 100) == 0) \
                rlog("WATCHDOG repatched " name " slot%d was=%p orig=%p (#%ld)", (slot), was, (void*)(origvar), nr); \
            restored++; \
        } \
    } \
} while (0)
    ENSURE_SLOT(17, my_present, o_present, "Present");
    ENSURE_SLOT(121, my_presentex, o_presentex, "PresentEx");
    ENSURE_SLOT(41, my_begin, o_begin, "BeginScene");
    ENSURE_SLOT(42, my_end, o_end, "EndScene");
    ENSURE_SLOT(43, my_clear, o_clear, "Clear");
    ENSURE_SLOT(47, my_vp, o_vp, "SetViewport");
    ENSURE_SLOT(16, my_reset, o_reset, "Reset");
    ENSURE_SLOT(23, my_ctex, o_ctex, "CreateTexture");
    ENSURE_SLOT(26, my_vb, o_vb, "CreateVertexBuffer");
    ENSURE_SLOT(27, my_ib, o_ib, "CreateIndexBuffer");
    ENSURE_SLOT(28, my_crt, o_crt, "CreateRenderTarget");
    ENSURE_SLOT(29, my_zs, o_zs, "CreateDepthStencilSurface");
    ENSURE_SLOT(36, my_cops, o_cops, "CreateOffscreenPlainSurface");
    ENSURE_SLOT(37, my_setrt, o_setrt, "SetRenderTarget");
    ENSURE_SLOT(39, my_setzs, o_setzs, "SetDepthStencilSurface");
    ENSURE_SLOT(44, my_settr, o_settr, "SetTransform");
    ENSURE_SLOT(57, my_setrs, o_setrs, "SetRenderState");
    ENSURE_SLOT(65, my_settex, o_settex, "SetTexture");
    ENSURE_SLOT(75, my_setscissor, o_setscissor, "SetScissorRect");
    ENSURE_SLOT(81, my_draw, o_draw, "DrawPrimitive");
    ENSURE_SLOT(82, my_drawi, o_drawi, "DrawIndexedPrimitive");
    ENSURE_SLOT(83, my_drawup, o_drawup, "DrawPrimitiveUP");
    ENSURE_SLOT(84, my_drawiup, o_drawiup, "DrawIndexedPrimitiveUP");
    ENSURE_SLOT(86, my_vdecl, o_vdecl, "CreateVertexDeclaration");
    ENSURE_SLOT(87, my_setdecl, o_setdecl, "SetVertexDeclaration");
    ENSURE_SLOT(89, my_setfvf, o_setfvf, "SetFVF");
    ENSURE_SLOT(91, my_vs, o_vs, "CreateVertexShader");
    ENSURE_SLOT(92, my_setvs, o_setvs, "SetVertexShader");
    ENSURE_SLOT(100, my_setstream, o_setstream, "SetStreamSource");
    ENSURE_SLOT(104, my_setidx, o_setidx, "SetIndices");
    ENSURE_SLOT(106, my_ps, o_ps, "CreatePixelShader");
    ENSURE_SLOT(107, my_setps, o_setps, "SetPixelShader");
#undef ENSURE_SLOT
    (void)restored;
}

static HRESULT WINAPI my_C9Ex2(UINT sdk, IDirect3D9Ex **out) {
    HRESULT hr = o_C9Ex(sdk, out);
    InterlockedIncrement(&g_r_c9ex);
    rlog("Direct3DCreate9Ex sdk=%08lx hr=%08lx out=%p", sdk, (unsigned long)hr, out?*out:NULL);
    if (SUCCEEDED(hr) && out && *out) patch_d3d(*out);
    return hr;
}
static IDirect3D9* WINAPI my_C92(UINT sdk) {
    IDirect3D9 *p = o_C9(sdk);
    InterlockedIncrement(&g_r_d3d9);
    rlog("Direct3DCreate9 sdk=%08lx ret=%p", sdk, p);
    return p;
}

static DWORD WINAPI r_wait(LPVOID unused) {
    (void)unused;
    HMODULE d3d9 = GetModuleHandleA("d3d9.dll");
    if (!d3d9) d3d9 = LoadLibraryA("d3d9.dll");
    rlog("early d3d9=%p", d3d9);
    for (int i = 0; i < 6000; i++) {
        d3d9 = GetModuleHandleA("d3d9.dll");
        if (d3d9) {
            void *p1 = (void*)GetProcAddress(d3d9, "Direct3DCreate9Ex");
            void *p2 = (void*)GetProcAddress(d3d9, "Direct3DCreate9");
            rlog("d3d9=%p Create9Ex=%p Create9=%p", d3d9, p1, p2);
            if (p1) {
                MH_STATUS s = MH_CreateHook(p1, (void*)&my_C9Ex2, (void**)&o_C9Ex);
                rlog("MH Create9Ex create=%d", (int)s);
                if (s == MH_OK) { MH_STATUS e = MH_EnableHook(p1); rlog("MH Create9Ex enable=%d", (int)e); }
            }
            return 0;
        }
        Sleep(50);
    }
    rlog("timeout waiting d3d9");
    return 0;
}

// periodic report from the independent diagnostic watchdog
void render_diag_report(void) {
    static volatile LONG last = 0;
    DWORD now = GetTickCount();
    LONG old = InterlockedCompareExchange(&last, 0, 0);
    if (old == 0) {
        old = (LONG)(g_r_start ? g_r_start : now);
        InterlockedCompareExchange(&last, old, 0);
        old = InterlockedCompareExchange(&last, 0, 0);
    }
    if ((DWORD)(now - (DWORD)old) < 5000) return;
    if (InterlockedCompareExchange(&last, (LONG)now, old) != old) return;
    rlog("STATS t=%lums d3d9=%ld c9ex=%ld present=%ld presentex=%ld begin=%ld end=%ld clear=%ld vp=%ld activity=%ld",
         now, g_r_d3d9, g_r_c9ex, g_r_present, g_r_presentex, g_r_begin, g_r_end, g_r_clear, g_r_vp, g_r_activity);
    rlog("PIPE1 draw=%ld(d=%ld di=%ld up=%ld diup=%ld fail=%ld) tex=%ld(ok%ld,f%ld) vb=%ld(ok%ld,f%ld) ib=%ld(ok%ld,f%ld) rt=%ld(ok%ld,f%ld) ops=%ld(ok%ld,f%ld) zs=%ld(ok%ld,f%ld) vs=%ld(ok%ld,f%ld) ps=%ld(ok%ld,f%ld) vdecl=%ld(ok%ld,f%ld)",
         g_x_draw, g_x_draw, g_x_drawi, g_x_drawup, g_x_drawiup, g_x_drawfail,
         g_x_ctex, g_x_ctex_ok, g_x_ctex_fail,
         g_x_vb, g_x_vb_ok, g_x_vb_fail,
         g_x_ib, g_x_ib_ok, g_x_ib_fail,
         g_x_rt, g_x_rt_ok, g_x_rt_fail,
         g_x_ops, g_x_ops_ok, g_x_ops_fail,
         g_x_zs, g_x_zs_ok, g_x_zs_fail,
         g_x_vs, g_x_vs_ok, g_x_vs_fail,
         g_x_ps, g_x_ps_ok, g_x_ps_fail,
         g_x_vdecl, g_x_vdecl_ok, g_x_vdecl_fail);
    rlog("PIPE2 setrs=%ld(f%ld) settex=%ld(nz%ld,f%ld) setvs=%ld(nz%ld,f%ld) setps=%ld(nz%ld,f%ld) setfvf=%ld(nz%ld,f%ld) setdecl=%ld(nz%ld,f%ld) setstream=%ld(nz%ld,f%ld) setidx=%ld(nz%ld,f%ld) setrt=%ld(nz%ld,f%ld) setzs=%ld(nz%ld,f%ld) settr=%ld(f%ld) scissor=%ld(f%ld) reset=%ld repatched=%ld",
         g_x_setrs, g_x_setrs_fail,
         g_x_settex, g_x_settex_nz, g_x_settex_fail,
         g_x_setvs, g_x_setvs_nz, g_x_setvs_fail,
         g_x_setps, g_x_setps_nz, g_x_setps_fail,
         g_x_setfvf, g_x_setfvf_nz, g_x_setfvf_fail,
         g_x_setdecl, g_x_setdecl_nz, g_x_setdecl_fail,
         g_x_setstream, g_x_setstream_nz, g_x_setstream_fail,
         g_x_setidx, g_x_setidx_nz, g_x_setidx_fail,
         g_x_setrt, g_x_setrt_nz, g_x_setrt_fail,
         g_x_setzs, g_x_setzs_nz, g_x_setzs_fail,
         g_x_settr, g_x_settr_fail,
         g_x_setscissor, g_x_setscissor_fail,
         g_x_reset, g_x_repatched);
}

static DWORD WINAPI diag_watchdog(LPVOID unused) {
    (void)unused;
    rlog("diag watchdog start");
    while (1) {
        ensure_device_patches();
        render_diag_report();
        Sleep(10);
    }
    return 0;
}

static void start_watchdog(void) {
    if (InterlockedCompareExchange(&g_watchdog_started, 1, 0) != 0) return;
    HANDLE th = CreateThread(NULL, 0, diag_watchdog, NULL, 0, NULL);
    if (th) {
        CloseHandle(th);
        rlog("diag watchdog thread created");
    } else {
        InterlockedExchange(&g_watchdog_started, 0);
        rlog("diag watchdog CreateThread FAILED err=%lu", GetLastError());
    }
}

void render_diag_start(void) {
    InitializeCriticalSection(&g_r_cs);
    g_r_start = GetTickCount();
    DeleteFileA("C:\\Windows\\Temp\\render.log");
    rlog("render diag start t=%lu", g_r_start);
    HANDLE th = CreateThread(NULL, 0, r_wait, NULL, 0, NULL);
    if (th) CloseHandle(th);
    start_watchdog();
}
