#define CINTERFACE
#define COBJMACROS
#include <windows.h>
#include <d3d9.h>
#include <stdio.h>
#include <string.h>

static CRITICAL_SECTION g_cs;
static HRESULT (WINAPI *g_orig_present)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*);
static HRESULT (WINAPI *g_orig_present_ex)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD);
static DWORD g_last_check = 0;
static int g_inited = 0;

static void logmsg(const char *fmt, ...) {
    char buf[1024]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof(buf), fmt, ap); va_end(ap);
    FILE *f = fopen("C:\\Windows\\Temp\\d3dcap.log", "a");
    if (f) { SYSTEMTIME st; GetLocalTime(&st); fprintf(f, "[%02d:%02d:%02d.%03d] %s\n", st.wHour, st.wMinute, st.wSecond, st.wMilliseconds, buf); fclose(f); }
}

static void save_bmp(const char *path, int w, int h, int pitch, const unsigned char *bits) {
    FILE *f = fopen(path, "wb"); if (!f) { logmsg("save_bmp fopen failed err=%lu", GetLastError()); return; }
    int rowsz = w * 4; int imgsz = rowsz * h;
    BITMAPFILEHEADER bf; BITMAPINFOHEADER bi; memset(&bf,0,sizeof(bf)); memset(&bi,0,sizeof(bi));
    bf.bfType = 0x4D42; bf.bfOffBits = sizeof(bf)+sizeof(bi); bf.bfSize = bf.bfOffBits + imgsz;
    bi.biSize = sizeof(bi); bi.biWidth = w; bi.biHeight = h; bi.biPlanes = 1; bi.biBitCount = 32; bi.biCompression = BI_RGB; bi.biSizeImage = imgsz;
    fwrite(&bf,1,sizeof(bf),f); fwrite(&bi,1,sizeof(bi),f);
    unsigned char *row = (unsigned char*)malloc(rowsz);
    for (int y = 0; y < h; y++) {
        const unsigned char *src = bits + (h - 1 - y) * pitch;
        memcpy(row, src, rowsz);
        for (int x = 3; x < rowsz; x += 4) row[x] = 0xFF; // force alpha
        fwrite(row, 1, rowsz, f);
    }
    free(row); fclose(f);
    logmsg("saved %s %dx%d pitch=%d", path, w, h, pitch);
}

static void do_capture(IDirect3DDevice9Ex *dev) {
    if (!dev) return;
    IDirect3DSurface9 *back = NULL, *sys = NULL, *rt = NULL;
    HRESULT hr = dev->lpVtbl->GetBackBuffer(dev, 0, 0, D3DBACKBUFFER_TYPE_MONO, &back);
    if (FAILED(hr) || !back) { logmsg("GetBackBuffer hr=%08lx", hr); return; }
    D3DSURFACE_DESC sd; memset(&sd,0,sizeof(sd)); back->lpVtbl->GetDesc(back, &sd);
    hr = dev->lpVtbl->CreateOffscreenPlainSurface(dev, sd.Width, sd.Height, D3DFMT_A8R8G8B8, D3DPOOL_SYSTEMMEM, &sys, NULL);
    if (FAILED(hr) || !sys) { logmsg("CreateOffscreenPlainSurface hr=%08lx", hr); back->lpVtbl->Release(back); return; }
    hr = dev->lpVtbl->GetRenderTargetData(dev, back, sys);
    if (FAILED(hr)) {
        logmsg("GetRenderTargetData(back) hr=%08lx, trying StretchRect", hr);
        hr = dev->lpVtbl->CreateRenderTarget(dev, sd.Width, sd.Height, sd.Format, D3DMULTISAMPLE_NONE, 0, FALSE, &rt, NULL);
        if (SUCCEEDED(hr) && rt) {
            hr = dev->lpVtbl->StretchRect(dev, back, NULL, rt, NULL, D3DTEXF_NONE);
            logmsg("StretchRect hr=%08lx", hr);
            if (SUCCEEDED(hr)) { hr = dev->lpVtbl->GetRenderTargetData(dev, rt, sys); logmsg("GetRenderTargetData(rt) hr=%08lx", hr); }
        }
    }
    if (SUCCEEDED(hr)) {
        D3DLOCKED_RECT lr; memset(&lr,0,sizeof(lr));
        hr = sys->lpVtbl->LockRect(sys, &lr, NULL, D3DLOCK_READONLY);
        if (SUCCEEDED(hr)) {
            save_bmp("C:\\Windows\\Temp\\game_cap.bmp", sd.Width, sd.Height, lr.Pitch, (const unsigned char*)lr.pBits);
            sys->lpVtbl->UnlockRect(sys);
        } else logmsg("LockRect hr=%08lx", hr);
    }
    if (rt) rt->lpVtbl->Release(rt);
    if (sys) sys->lpVtbl->Release(sys);
    back->lpVtbl->Release(back);
}

static HRESULT WINAPI my_present(IDirect3DDevice9Ex *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty) {
    if (TryEnterCriticalSection(&g_cs)) {
        DWORD now = GetTickCount();
        if (now - g_last_check > 200) {
            g_last_check = now;
            if (GetFileAttributesA("C:\\Windows\\Temp\\d3dcap_now.txt") != INVALID_FILE_ATTRIBUTES) {
                DeleteFileA("C:\\Windows\\Temp\\d3dcap_now.txt");
                do_capture(dev);
            }
        }
        LeaveCriticalSection(&g_cs);
    }
    return g_orig_present(dev, src, dst, hwnd, dirty);
}

static HRESULT WINAPI my_present_ex(IDirect3DDevice9Ex *dev, const RECT *src, const RECT *dst, HWND hwnd, const RGNDATA *dirty, DWORD flags) {
    if (TryEnterCriticalSection(&g_cs)) {
        DWORD now = GetTickCount();
        if (now - g_last_check > 200) {
            g_last_check = now;
            if (GetFileAttributesA("C:\\Windows\\Temp\\d3dcap_now.txt") != INVALID_FILE_ATTRIBUTES) {
                DeleteFileA("C:\\Windows\\Temp\\d3dcap_now.txt");
                do_capture(dev);
            }
        }
        LeaveCriticalSection(&g_cs);
    }
    return g_orig_present_ex(dev, src, dst, hwnd, dirty, flags);
}

static DWORD WINAPI init_thread(LPVOID unused) {
    InitializeCriticalSection(&g_cs);
    logmsg("d3dcap init start");
    HMODULE d3d9 = GetModuleHandleA("d3d9.dll");
    if (!d3d9) d3d9 = LoadLibraryA("d3d9.dll");
    if (!d3d9) { logmsg("no d3d9.dll err=%lu", GetLastError()); return 0; }
    typedef HRESULT (WINAPI *Create9Ex_t)(UINT, IDirect3D9Ex**);
    Create9Ex_t create = (Create9Ex_t)GetProcAddress(d3d9, "Direct3DCreate9Ex");
    if (!create) { logmsg("no Direct3DCreate9Ex"); return 0; }
    IDirect3D9Ex *d3d = NULL;
    HRESULT hr = create(D3D_SDK_VERSION, &d3d);
    logmsg("Direct3DCreate9Ex hr=%08lx d3d=%p", hr, d3d);
    if (FAILED(hr) || !d3d) return 0;
    WNDCLASSA wc; memset(&wc,0,sizeof(wc)); wc.lpfnWndProc = DefWindowProcA; wc.hInstance = GetModuleHandleA(NULL); wc.lpszClassName = "D3DCapTempWnd";
    RegisterClassA(&wc);
    HWND hwnd = CreateWindowA("D3DCapTempWnd", "cap", WS_OVERLAPPEDWINDOW, 0, 0, 64, 64, NULL, NULL, wc.hInstance, NULL);
    D3DPRESENT_PARAMETERS pp; memset(&pp,0,sizeof(pp));
    pp.Windowed = TRUE; pp.SwapEffect = D3DSWAPEFFECT_DISCARD; pp.hDeviceWindow = hwnd;
    pp.BackBufferWidth = 64; pp.BackBufferHeight = 64; pp.BackBufferFormat = D3DFMT_X8R8G8B8; pp.BackBufferCount = 1;
    IDirect3DDevice9Ex *dev = NULL;
    hr = d3d->lpVtbl->CreateDeviceEx(d3d, D3DADAPTER_DEFAULT, D3DDEVTYPE_HAL, hwnd, D3DCREATE_SOFTWARE_VERTEXPROCESSING, &pp, NULL, &dev);
    logmsg("CreateDeviceEx(temp) hr=%08lx dev=%p", hr, dev);
    if (SUCCEEDED(hr) && dev) {
        void **vt = *(void***)dev;
        logmsg("temp dev vtable=%p slot17=%p slot18=%p", vt, vt[17], vt[18]);
        DWORD old = 0;
        if (VirtualProtect(&vt[17], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
            g_orig_present = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*))vt[17];
            vt[17] = (void*)my_present;
            VirtualProtect(&vt[17], sizeof(void*), old, &old);
            logmsg("PATCHED Present slot %p orig=%p new=%p", &vt[17], g_orig_present, my_present);
            g_inited = 1;
        } else logmsg("VirtualProtect failed err=%lu", GetLastError());
        if (VirtualProtect(&vt[121], sizeof(void*), PAGE_EXECUTE_READWRITE, &old)) {
            g_orig_present_ex = (HRESULT (WINAPI*)(IDirect3DDevice9Ex*, const RECT*, const RECT*, HWND, const RGNDATA*, DWORD))vt[121];
            vt[121] = (void*)my_present_ex;
            VirtualProtect(&vt[121], sizeof(void*), old, &old);
            logmsg("PATCHED PresentEx slot %p orig=%p new=%p", &vt[121], g_orig_present_ex, my_present_ex);
            g_inited = 1;
        } else logmsg("VirtualProtect PresentEx failed err=%lu", GetLastError());
        dev->lpVtbl->Release(dev);
    }
    d3d->lpVtbl->Release(d3d);
    if (hwnd) DestroyWindow(hwnd);
    logmsg("d3dcap init done inited=%d", g_inited);
    return 0;
}

BOOL WINAPI DllMain(HINSTANCE h, DWORD reason, LPVOID res) {
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(h);
        HANDLE th = CreateThread(NULL, 0, init_thread, NULL, 0, NULL);
        if (th) CloseHandle(th);
    }
    return TRUE;
}
