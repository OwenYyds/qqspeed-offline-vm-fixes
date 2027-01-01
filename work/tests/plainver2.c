/* plainver2.c — standalone harness to load a DLL by path and dump its in-memory image.
 * Build: x86_64-w64-mingw32-gcc -O2 -municode -static plainver2.c -o plainver2.exe
 * Usage: plainver2.exe [dll_path] [dump_path] [--call] [--wait]
 * Does NOT touch any other process; only LoadLibraryExW in its own process.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <stdarg.h>
#include <wchar.h>
#include <stdlib.h>

static FILE *g_log = NULL;

static void logw(const wchar_t *fmt, ...) {
    wchar_t buf[4096];
    va_list ap;
    va_start(ap, fmt);
    _vsnwprintf(buf, 4095, fmt, ap);
    va_end(ap);
    buf[4095] = 0;

    wprintf(L"%ls\n", buf);
    fflush(stdout);
    if (g_log) {
        char u8[8192];
        int n = WideCharToMultiByte(CP_UTF8, 0, buf, -1, u8, sizeof(u8) - 2, NULL, NULL);
        if (n > 0) {
            u8[n - 1] = '\n';
            fwrite(u8, 1, (size_t)n, g_log);
            fflush(g_log);
        }
    }
}

static int prot_readable(DWORD p) {
    DWORD b = p & 0xff;
    return b == PAGE_READONLY || b == PAGE_READWRITE || b == PAGE_WRITECOPY ||
           b == PAGE_EXECUTE_READ || b == PAGE_EXECUTE_READWRITE || b == PAGE_EXECUTE_WRITECOPY;
}

static const wchar_t *prot_name(DWORD p) {
    DWORD b = p & 0xff;
    switch (b) {
        case PAGE_NOACCESS: return L"NOACCESS";
        case PAGE_READONLY: return L"READONLY";
        case PAGE_READWRITE: return L"READWRITE";
        case PAGE_WRITECOPY: return L"WRITECOPY";
        case PAGE_EXECUTE: return L"EXECUTE";
        case PAGE_EXECUTE_READ: return L"EXECUTE_READ";
        case PAGE_EXECUTE_READWRITE: return L"EXECUTE_READWRITE";
        case PAGE_EXECUTE_WRITECOPY: return L"EXECUTE_WRITECOPY";
        default: return L"?";
    }
}

static const char *EXPORTS[17] = {
    "GetFileVersionInfoA", "GetFileVersionInfoByHandle", "GetFileVersionInfoExA",
    "GetFileVersionInfoExW", "GetFileVersionInfoSizeA", "GetFileVersionInfoSizeExA",
    "GetFileVersionInfoSizeExW", "GetFileVersionInfoSizeW", "GetFileVersionInfoW",
    "VerFindFileA", "VerFindFileW", "VerInstallFileA", "VerInstallFileW",
    "VerLanguageNameA", "VerLanguageNameW", "VerQueryValueA", "VerQueryValueW"
};

int wmain(int argc, wchar_t **argv) {
    const wchar_t *dll_path = L"version.dll";
    const wchar_t *dump_path = L"version_dump.bin";
    int do_call = 0, do_wait = 0, i;

    for (i = 1; i < argc; i++) {
        if (wcscmp(argv[i], L"--call") == 0) do_call = 1;
        else if (wcscmp(argv[i], L"--wait") == 0) do_wait = 1;
        else if (i == 1) dll_path = argv[i];
        else if (i == 2) dump_path = argv[i];
    }

    g_log = fopen("plainver2_log.txt", "wb");

    {
        wchar_t exe[MAX_PATH], cwd[MAX_PATH];
        GetModuleFileNameW(NULL, exe, MAX_PATH);
        GetCurrentDirectoryW(MAX_PATH, cwd);
        logw(L"=== plainver2 pid=%lu exe=%ls cwd=%ls", GetCurrentProcessId(), exe, cwd);
    }
    logw(L"args: dll=%ls dump=%ls --call=%d --wait=%d", dll_path, dump_path, do_call, do_wait);

    SetLastError(0);
    HMODULE h = LoadLibraryExW(dll_path, NULL, 0);
    DWORD err = GetLastError();
    logw(L"plainver2 loading %ls", dll_path);
    logw(L"LoadLibraryExW -> 0x%p err=%lu", (void *)h, err);
    if (!h) {
        logw(L"RESULT: LOAD_FAILED err=%lu", err);
        if (g_log) fclose(g_log);
        return 2;
    }

    {
        wchar_t full[MAX_PATH];
        DWORD n = GetModuleFileNameW(h, full, MAX_PATH);
        logw(L"loaded module path: %ls", n ? full : L"(unknown)");
    }
    for (i = 0; i < 17; i++) {
        FARPROC p = GetProcAddress(h, EXPORTS[i]);
        logw(L"export %-28hs -> 0x%p", EXPORTS[i], (void *)p);
    }

    /* Parse in-memory PE headers */
    IMAGE_DOS_HEADER *dos = (IMAGE_DOS_HEADER *)h;
    DWORD img_size = 0;
    if (dos->e_magic == IMAGE_DOS_SIGNATURE) {
        IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)((BYTE *)h + dos->e_lfanew);
        if (nt->Signature == IMAGE_NT_SIGNATURE) {
            logw(L"PE: base=0x%p SizeOfImage=0x%lx EntryRVA=0x%lx OrigImageBase=0x%llx Sections=%u Magic=0x%x",
                 (void *)h, (unsigned long)nt->OptionalHeader.SizeOfImage,
                 (unsigned long)nt->OptionalHeader.AddressOfEntryPoint,
                 (unsigned long long)nt->OptionalHeader.ImageBase,
                 nt->FileHeader.NumberOfSections, nt->OptionalHeader.Magic);
            img_size = nt->OptionalHeader.SizeOfImage;
            {
                IMAGE_SECTION_HEADER *sec = IMAGE_FIRST_SECTION(nt);
                unsigned s;
                for (s = 0; s < nt->FileHeader.NumberOfSections; s++) {
                    char nm[9];
                    memcpy(nm, sec[s].Name, 8);
                    nm[8] = 0;
                    logw(L"sec[%02u] %-8.8hs VA=0x%lx VSize=0x%lx RawSize=0x%lx RawPtr=0x%lx Char=0x%lx",
                         s, nm,
                         (unsigned long)sec[s].VirtualAddress, (unsigned long)sec[s].Misc.VirtualSize,
                         (unsigned long)sec[s].SizeOfRawData, (unsigned long)sec[s].PointerToRawData,
                         (unsigned long)sec[s].Characteristics);
                    logw(L"  sec[%02u] first16: %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x %02x",
                         s,
                         ((BYTE *)h)[sec[s].VirtualAddress + 0], ((BYTE *)h)[sec[s].VirtualAddress + 1],
                         ((BYTE *)h)[sec[s].VirtualAddress + 2], ((BYTE *)h)[sec[s].VirtualAddress + 3],
                         ((BYTE *)h)[sec[s].VirtualAddress + 4], ((BYTE *)h)[sec[s].VirtualAddress + 5],
                         ((BYTE *)h)[sec[s].VirtualAddress + 6], ((BYTE *)h)[sec[s].VirtualAddress + 7],
                         ((BYTE *)h)[sec[s].VirtualAddress + 8], ((BYTE *)h)[sec[s].VirtualAddress + 9],
                         ((BYTE *)h)[sec[s].VirtualAddress + 10], ((BYTE *)h)[sec[s].VirtualAddress + 11],
                         ((BYTE *)h)[sec[s].VirtualAddress + 12], ((BYTE *)h)[sec[s].VirtualAddress + 13],
                         ((BYTE *)h)[sec[s].VirtualAddress + 14], ((BYTE *)h)[sec[s].VirtualAddress + 15]);
                }
            }
        }
    }

    /* Dump the whole image (unreadable pages left zeroed) */
    if (img_size > 0 && img_size <= 0x40000000u) {
        BYTE *buf = (BYTE *)VirtualAlloc(NULL, img_size, MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
        if (!buf) {
            logw(L"DUMP: VirtualAlloc(%lu) failed err=%lu", (unsigned long)img_size, GetLastError());
        } else {
            DWORD off = 0;
            DWORD zeroed = 0, copied = 0;
            memset(buf, 0, img_size);
            while (off < img_size) {
                MEMORY_BASIC_INFORMATION mbi;
                DWORD chunk;
                if (VirtualQuery((BYTE *)h + off, &mbi, sizeof(mbi)) == 0) {
                    logw(L"DUMP: VirtualQuery at +0x%lx failed err=%lu", (unsigned long)off, GetLastError());
                    break;
                }
                {
                    BYTE *rend = (BYTE *)mbi.BaseAddress + mbi.RegionSize;
                    BYTE *want_end = (BYTE *)h + img_size;
                    if (rend > want_end) rend = want_end;
                    chunk = (DWORD)(rend - ((BYTE *)h + off));
                }
                {
                    int rd = (mbi.State == MEM_COMMIT) && prot_readable(mbi.Protect);
                    logw(L"region +0x%lx size=0x%lx state=0x%lx protect=0x%lx (%ls) type=0x%lx -> %ls",
                         (unsigned long)off, (unsigned long)chunk, (unsigned long)mbi.State,
                         (unsigned long)mbi.Protect, prot_name(mbi.Protect), (unsigned long)mbi.Type,
                         rd ? L"copy" : L"zero");
                    if (rd) {
                        memcpy(buf + off, (BYTE *)h + off, chunk);
                        copied += chunk;
                    } else {
                        zeroed += chunk;
                    }
                }
                off += chunk;
                if (chunk == 0) break;
            }
            {
                FILE *f = _wfopen(dump_path, L"wb");
                if (f) {
                    size_t w = fwrite(buf, 1, img_size, f);
                    fclose(f);
                    logw(L"DUMP: wrote %lu bytes (copied=%lu zeroed=%lu) -> %ls",
                         (unsigned long)w, (unsigned long)copied, (unsigned long)zeroed, dump_path);
                } else {
                    logw(L"DUMP: cannot open %ls for writing err=%lu", dump_path, GetLastError());
                }
            }
            VirtualFree(buf, 0, MEM_RELEASE);
        }
    } else {
        logw(L"DUMP: skipped (bad img_size=0x%lx)", (unsigned long)img_size);
    }

    /* Optional: call a couple of exported APIs to see if they work */
    if (do_call) {
        wchar_t self[MAX_PATH];
        GetModuleFileNameW(NULL, self, MAX_PATH);
        logw(L"--call: calling exports on own exe %ls", self);
        {
            typedef DWORD (WINAPI *PFN_SIZE)(LPCWSTR, LPDWORD);
            typedef BOOL (WINAPI *PFN_GET)(LPCWSTR, DWORD, DWORD, LPVOID);
            typedef BOOL (WINAPI *PFN_QUERY)(LPCVOID, LPCWSTR, LPVOID *, PUINT);
            PFN_SIZE pSize = (PFN_SIZE)GetProcAddress(h, "GetFileVersionInfoSizeW");
            PFN_GET pGet = (PFN_GET)GetProcAddress(h, "GetFileVersionInfoW");
            PFN_QUERY pQuery = (PFN_QUERY)GetProcAddress(h, "VerQueryValueW");
            DWORD handle = 0;
            DWORD sz = 0;
            SetLastError(0);
            if (pSize) {
                sz = pSize(self, &handle);
                logw(L"--call GetFileVersionInfoSizeW -> %lu (handle=0x%lx) err=%lu", (unsigned long)sz, (unsigned long)handle, GetLastError());
            } else {
                logw(L"--call GetFileVersionInfoSizeW export missing");
            }
            if (pGet && sz > 0) {
                LPVOID vb = HeapAlloc(GetProcessHeap(), 0, sz);
                BOOL ok;
                SetLastError(0);
                ok = pGet(self, 0, sz, vb);
                logw(L"--call GetFileVersionInfoW -> %d err=%lu", (int)ok, GetLastError());
                if (ok && pQuery) {
                    LPVOID pv = NULL;
                    UINT len = 0;
                    BOOL ok2;
                    SetLastError(0);
                    ok2 = pQuery(vb, L"\\", &pv, &len);
                    logw(L"--call VerQueryValueW -> %d len=%u ptr=%p err=%lu", (int)ok2, len, pv, GetLastError());
                    if (ok2 && pv && len >= sizeof(VS_FIXEDFILEINFO)) {
                        VS_FIXEDFILEINFO *fi = (VS_FIXEDFILEINFO *)pv;
                        logw(L"--call VS_FIXEDFILEINFO sig=0x%lx ver=%u.%u.%u.%u",
                             (unsigned long)fi->dwSignature,
                             (unsigned)(fi->dwFileVersionMS >> 16), (unsigned)(fi->dwFileVersionMS & 0xffff),
                             (unsigned)(fi->dwFileVersionLS >> 16), (unsigned)(fi->dwFileVersionLS & 0xffff));
                    }
                }
                HeapFree(GetProcessHeap(), 0, vb);
            }
        }
    }

    if (do_wait) {
        logw(L"--wait: sleeping 60s pid=%lu", GetCurrentProcessId());
        Sleep(60000);
    }

    logw(L"RESULT: LOAD_OK");
    if (g_log) fclose(g_log);
    return 0;
}
