/* hookprobe.c - 独立进程探针（不接触 GameApp / ACE）
 * 1) 加载目标 DLL 前后对所有已加载模块的可执行节做快照并 diff，找出被 inline hook/patch 的位置
 * 2) 对 ws2_32 常用导出打印地址与头部字节
 * 3) 本机监听 127.0.0.1:0，再 connect 公网测试 IP 的同一端口，检测 connect 是否被重定向到 127.0.0.1
 * Build: x86_64-w64-mingw32-gcc -O2 -municode -static -o hookprobe.exe hookprobe.c -lpsapi -lws2_32
 */
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <wchar.h>
#include <string.h>

#define MAXMODS 512
#define MAXSECS 24
#define PRN 200

static FILE *g_log = NULL;

static char *w2u8(const wchar_t *w, char *out, int n) {
    out[0] = 0;
    if (!w) return out;
    WideCharToMultiByte(CP_UTF8, 0, w, -1, out, n, NULL, NULL);
    out[n - 1] = 0;
    return out;
}
static void LOGF(const char *fmt, ...) {
    char buf[2048]; va_list ap; va_start(ap, fmt); vsnprintf(buf, sizeof(buf), fmt, ap); va_end(ap);
    printf("%s\n", buf); fflush(stdout);
    if (g_log) { fprintf(g_log, "%s\n", buf); fflush(g_log); }
}

typedef struct {
    DWORD rva;
    DWORD sz;
    BYTE *bytes;
    DWORD readable; /* bytes copied */
} SecSnap;

typedef struct {
    char name[80];
    ULONG_PTR base;
    SIZE_T size;
    int nsec;
    SecSnap sec[MAXSECS];
} ModSnap;

static ModSnap g_before[MAXMODS], g_after[MAXMODS];
static int g_nb = 0, g_na = 0;
static HMODULE g_mods_after[1024]; static DWORD g_nmods_after = 0;

static int is_readable(DWORD prot) {
    if (prot & PAGE_GUARD) return 0;
    prot &= 0xff;
    return prot == PAGE_READONLY || prot == PAGE_READWRITE || prot == PAGE_WRITECOPY ||
           prot == PAGE_EXECUTE_READ || prot == PAGE_EXECUTE_READWRITE || prot == PAGE_EXECUTE_WRITECOPY;
}

static void take_snapshot(ModSnap *arr, int *pn, HMODULE *mods_out, DWORD *pneed) {
    int n = 0;
    HMODULE mods[1024]; DWORD need = 0;
    HANDLE hp = GetCurrentProcess();
    if (!EnumProcessModulesEx(hp, mods, sizeof(mods), &need, LIST_MODULES_ALL)) {
        LOGF("EnumProcessModulesEx failed err=%lu", GetLastError()); *pn = 0; return;
    }
    int cnt = need / (DWORD)sizeof(HMODULE);
    if (cnt > 1024) cnt = 1024;
    if (mods_out) { memcpy(mods_out, mods, cnt * sizeof(HMODULE)); *pneed = need; }
    for (int i = 0; i < cnt && n < MAXMODS; i++) {
        MODULEINFO mi; char nm[80];
        if (!GetModuleInformation(hp, mods[i], &mi, sizeof(mi))) continue;
        if (!GetModuleBaseNameA(hp, mods[i], nm, sizeof(nm))) snprintf(nm, sizeof(nm), "mod_%p", (void*)mods[i]);
        ModSnap *m = &arr[n];
        memset(m, 0, sizeof(*m));
        snprintf(m->name, sizeof(m->name), "%s", nm);
        m->base = (ULONG_PTR)mi.lpBaseOfDll;
        m->size = mi.SizeOfImage;
        {
            IMAGE_DOS_HEADER *dos = (IMAGE_DOS_HEADER*)m->base;
            if (dos->e_magic != IMAGE_DOS_SIGNATURE) { n++; continue; }
            IMAGE_NT_HEADERS64 *nt = (IMAGE_NT_HEADERS64*)(m->base + dos->e_lfanew);
            if (nt->Signature != IMAGE_NT_SIGNATURE || nt->FileHeader.Machine != IMAGE_FILE_MACHINE_AMD64) { n++; continue; }
            IMAGE_SECTION_HEADER *sh = IMAGE_FIRST_SECTION(nt);
            for (int s = 0; s < nt->FileHeader.NumberOfSections && m->nsec < MAXSECS; s++) {
                if (!(sh[s].Characteristics & IMAGE_SCN_MEM_EXECUTE)) continue;
                DWORD vsz = sh[s].Misc.VirtualSize ? sh[s].Misc.VirtualSize : sh[s].SizeOfRawData;
                if (vsz == 0 || vsz > (64u << 20)) continue;
                DWORD rva = sh[s].VirtualAddress;
                if ((SIZE_T)rva + vsz > m->size) vsz = (DWORD)(m->size - rva);
                BYTE *buf = (BYTE*)calloc(1, vsz ? vsz : 1);
                if (!buf) continue;
                DWORD copied = 0;
                BYTE *va = (BYTE*)(m->base + rva);
                DWORD off = 0;
                while (off < vsz) {
                    MEMORY_BASIC_INFORMATION mbi;
                    if (!VirtualQuery(va + off, &mbi, sizeof(mbi))) break;
                    SIZE_T chunk = mbi.RegionSize - ((ULONG_PTR)(va + off) - (ULONG_PTR)mbi.BaseAddress);
                    if (chunk > vsz - off) chunk = vsz - off;
                    if (mbi.State == MEM_COMMIT && is_readable(mbi.Protect)) {
                        SIZE_T got = 0;
                        if (ReadProcessMemory(hp, va + off, buf + off, chunk, &got)) copied += (DWORD)got;
                    }
                    off += (DWORD)chunk;
                    if (chunk == 0) break;
                }
                m->sec[m->nsec].rva = rva; m->sec[m->nsec].sz = vsz; m->sec[m->nsec].bytes = buf; m->sec[m->nsec].readable = copied;
                m->nsec++;
            }
        }
        n++;
    }
    *pn = n;
    if (pneed) *pneed = cnt;
}

static void annot(DWORD_PTR a, char *out, int n, HMODULE *mods, int cnt) {
    HANDLE hp = GetCurrentProcess();
    for (int i = 0; i < cnt; i++) {
        MODULEINFO mi; char nm[80];
        if (!GetModuleInformation(hp, mods[i], &mi, sizeof(mi))) continue;
        DWORD_PTR b = (DWORD_PTR)mi.lpBaseOfDll, e = b + mi.SizeOfImage;
        if (a >= b && a < e) {
            if (!GetModuleBaseNameA(hp, mods[i], nm, sizeof(nm))) snprintf(nm, sizeof(nm), "mod");
            snprintf(out, n, "%s+0x%llx", nm, (unsigned long long)(a - b));
            return;
        }
    }
    snprintf(out, n, "0x%llx", (unsigned long long)a);
}

static void print_hex(const BYTE *b, DWORD n) {
    char line[400]; int p = 0;
    for (DWORD i = 0; i < n && i < 64 && p < (int)sizeof(line) - 4; i++) p += snprintf(line + p, sizeof(line) - p, "%02x", b[i]);
    LOGF("    bytes: %s", line);
}

static void decode_head(DWORD_PTR addr, const BYTE *b, DWORD n, HMODULE *mods, int cnt) {
    char a1[160], a2[160];
    if (n < 5) return;
    if (b[0] == 0xE9 || b[0] == 0xE8) {
        INT32 rel; memcpy(&rel, b + 1, 4);
        DWORD_PTR tgt = addr + 5 + rel;
        annot(tgt, a2, sizeof(a2), mods, cnt);
        LOGF("    decode: %s rel32 -> %s", b[0] == 0xE9 ? "JMP" : "CALL", a2);
    } else if (b[0] == 0xFF && b[1] == 0x25 && n >= 6) {
        INT32 disp; memcpy(&disp, b + 2, 4);
        DWORD_PTR slot = addr + 6 + disp, tgt = 0;
        ReadProcessMemory(GetCurrentProcess(), (LPCVOID)slot, &tgt, sizeof(tgt), NULL);
        annot(tgt, a2, sizeof(a2), mods, cnt);
        LOGF("    decode: JMP qword [%p] (slot rel=%ld) -> %s", (void*)slot, (long)disp, a2);
    } else if (b[0] == 0x48 && b[1] == 0xB8 && n >= 10) {
        unsigned long long imm; memcpy(&imm, b + 2, 8);
        annot((DWORD_PTR)imm, a2, sizeof(a2), mods, cnt);
        LOGF("    decode: mov rax, imm64 -> %s", a2);
    } else if (b[0] == 0x48 && b[1] == 0x89 && b[2] == 0x05 && n >= 7) {
        INT32 disp; memcpy(&disp, b + 3, 4);
        LOGF("    decode: mov [rip+0x%x], rax -> slot %p", disp, (void*)(addr + 7 + disp));
    } else if (b[0] == 0xCC) {
        LOGF("    decode: INT3");
    }
    (void)a1;
}

static void diff_snapshots(void) {
    for (int i = 0; i < g_nb; i++) {
        ModSnap *b = &g_before[i];
        int j = -1;
        for (int k = 0; k < g_na; k++) if (g_after[k].base == b->base) { j = k; break; }
        if (j < 0) { LOGF("MOD GONE after load: %s %p", b->name, (void*)b->base); continue; }
        ModSnap *a = &g_after[j];
        for (int s = 0; s < b->nsec; s++) {
            for (int t = 0; t < a->nsec; t++) {
                if (a->sec[t].rva != b->sec[s].rva) continue;
                DWORD n = b->sec[s].sz < a->sec[t].sz ? b->sec[s].sz : a->sec[t].sz;
                int printed = 0;
                DWORD i2 = 0;
                while (i2 < n) {
                    if (b->sec[s].bytes[i2] != a->sec[t].bytes[i2]) {
                        DWORD st = i2, en = i2 + 1;
                        while (en < n && (en - st) < 128 && b->sec[s].bytes[en] != a->sec[t].bytes[en]) en++;
                        if (printed < 40) {
                            LOGF("DIFF %s rva=0x%lx len=%lu", b->name, (unsigned long)(a->sec[t].rva + st), (unsigned long)(en - st));
                            print_hex(b->sec[s].bytes + st, en - st);
                            print_hex(a->sec[t].bytes + st, en - st);
                            char an[160];
                            annot((DWORD_PTR)(a->base + a->sec[t].rva + st), an, sizeof(an), g_mods_after, g_nmods_after);
                            LOGF("    at %s", an);
                            decode_head((DWORD_PTR)(a->base + a->sec[t].rva + st), a->sec[t].bytes + st, en - st, g_mods_after, g_nmods_after);
                            printed++;
                        }
                        i2 = en;
                    } else i2++;
                }
            }
        }
    }
    for (int k = 0; k < g_na; k++) {
        int found = 0;
        for (int i = 0; i < g_nb; i++) if (g_before[i].base == g_after[k].base) { found = 1; break; }
        if (!found) LOGF("MOD NEW after load: %s base=%p size=0x%llx", g_after[k].name, (void*)g_after[k].base, (unsigned long long)g_after[k].size);
    }
}

static void probe_exports(const char *dll, const char **names, int nnames) {
    HMODULE m = GetModuleHandleA(dll);
    if (!m) { LOGF("EXPORT %s not loaded", dll); return; }
    for (int i = 0; i < nnames; i++) {
        FARPROC p = GetProcAddress(m, names[i]);
        if (!p) { LOGF("EXPORT %s!%s = NULL", dll, names[i]); continue; }
        BYTE b[32]; SIZE_T got = 0;
        ReadProcessMemory(GetCurrentProcess(), (LPCVOID)p, b, sizeof(b), &got);
        char hx[80]; int pos = 0;
        for (int k = 0; k < (int)got && k < 16; k++) pos += snprintf(hx + pos, sizeof(hx) - pos, "%02x", b[k]);
        LOGF("EXPORT %s!%s = %p head[%d]=%s", dll, names[i], (void*)p, (int)got, hx);
    }
}

static int test_one(const char *ip, int port, SOCKET ls) {
    SOCKET c = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if (c == INVALID_SOCKET) { LOGF("CONNECTTEST socket fail err=%d", WSAGetLastError()); return -1; }
    u_long nb = 1; ioctlsocket(c, FIONBIO, &nb);
    struct sockaddr_in ta; memset(&ta, 0, sizeof(ta)); ta.sin_family = AF_INET; ta.sin_port = htons((u_short)port);
    inet_pton(AF_INET, ip, &ta.sin_addr);
    DWORD t0 = GetTickCount();
    int r = connect(c, (struct sockaddr*)&ta, sizeof(ta));
    int e1 = WSAGetLastError();
    LOGF("CONNECTTEST connect(%s:%d) -> %d err=%d", ip, port, r, e1);
    fd_set wr, ex; FD_ZERO(&wr); FD_ZERO(&ex); FD_SET(c, &wr); FD_SET(c, &ex);
    struct timeval tv = { 2, 0 };
    int sel = select(0, NULL, &wr, &ex, &tv);
    DWORD el = GetTickCount() - t0;
    int err = 0, elen = sizeof(err); getsockopt(c, SOL_SOCKET, SO_ERROR, (char*)&err, &elen);
    LOGF("CONNECTTEST   select=%d elapsed=%lums SO_ERROR=%d", sel, (unsigned long)el, err);
    int redirected = 0;
    if (sel > 0 && FD_ISSET(c, &wr) && err == 0) {
        struct sockaddr_in ca; int calen = sizeof(ca); memset(&ca, 0, sizeof(ca));
        if (getpeername(c, (struct sockaddr*)&ca, &calen) == 0) {
            char ipbuf[64] = ""; inet_ntop(AF_INET, &ca.sin_addr, ipbuf, sizeof(ipbuf));
            LOGF("CONNECTTEST   CONNECTED peer=%s:%d", ipbuf, ntohs(ca.sin_port));
            if (!strcmp(ipbuf, "127.0.0.1")) redirected = 1;
        }
        if (ls != INVALID_SOCKET) {
            fd_set rs; FD_ZERO(&rs); FD_SET(ls, &rs);
            struct timeval tv2 = { 0, 300000 };
            int s2 = select(0, &rs, NULL, NULL, &tv2);
            if (s2 > 0) {
                struct sockaddr_in pa; int palen = sizeof(pa);
                SOCKET as = accept(ls, (struct sockaddr*)&pa, &palen);
                if (as != INVALID_SOCKET) {
                    char pip[64] = ""; inet_ntop(AF_INET, &pa.sin_addr, pip, sizeof(pip));
                    LOGF("CONNECTTEST   LOCAL LISTENER GOT CONNECTION from %s:%d  => REDIRECTED", pip, ntohs(pa.sin_port));
                    closesocket(as);
                    redirected = 1;
                }
            } else {
                LOGF("CONNECTTEST   listener select=%d (no accept)", s2);
            }
        }
    }
    closesocket(c);
    return redirected;
}

static SOCKET try_listen(int port) {
    SOCKET s = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    if (s == INVALID_SOCKET) return INVALID_SOCKET;
    BOOL yes = TRUE; setsockopt(s, SOL_SOCKET, SO_REUSEADDR, (const char*)&yes, sizeof(yes));
    struct sockaddr_in la; memset(&la, 0, sizeof(la)); la.sin_family = AF_INET; la.sin_addr.s_addr = htonl(INADDR_LOOPBACK); la.sin_port = htons((u_short)port);
    if (bind(s, (struct sockaddr*)&la, sizeof(la)) != 0) {
        LOGF("CONNECTTEST bind 127.0.0.1:%d failed err=%d", port, WSAGetLastError());
        closesocket(s);
        return INVALID_SOCKET;
    }
    listen(s, 16);
    LOGF("CONNECTTEST listener on 127.0.0.1:%d", port);
    return s;
}

static void connect_test(void) {
    WSADATA wsa;
    if (WSAStartup(MAKEWORD(2,2), &wsa) != 0) { LOGF("CONNECTTEST WSAStartup fail"); return; }
    const int lports[] = { 27015, 27016, 27017 };
    const char *ips[] = { "198.51.100.1", "203.0.113.1", "8.8.8.8", "101.43.73.50" };
    for (int p = 0; p < 3; p++) {
        SOCKET ls = try_listen(lports[p]);
        if (ls == INVALID_SOCKET) continue;
        for (int i = 0; i < 4; i++) test_one(ips[i], lports[p], ls);
        closesocket(ls);
    }
    SOCKET ls = try_listen(0);
    if (ls != INVALID_SOCKET) {
        struct sockaddr_in la; int llen = sizeof(la); memset(&la, 0, sizeof(la));
        getsockname(ls, (struct sockaddr*)&la, &llen);
        int port = ntohs(la.sin_port);
        LOGF("CONNECTTEST random port control = %d", port);
        test_one("198.51.100.1", port, ls);
        test_one("8.8.8.8", port, ls);
        closesocket(ls);
    }
}

static void dump_targets(void) {
    HMODULE ws = GetModuleHandleA("ws2_32.dll");
    HMODULE nt = GetModuleHandleA("ntdll.dll");
    struct { const char *nm; HMODULE m; const char *fn; } tab[] = {
        { "ws2_connect", ws, "connect" },
        { "ws2_send", ws, "send" },
        { "nt_DbgUiRemoteBreakin", nt, "DbgUiRemoteBreakin" },
        { "nt_NtProtectVirtualMemory", nt, "NtProtectVirtualMemory" },
    };
    for (int i = 0; i < 4; i++) {
        if (!tab[i].m) continue;
        FARPROC p = GetProcAddress(tab[i].m, tab[i].fn);
        if (!p) continue;
        BYTE b[16]; SIZE_T got = 0; ReadProcessMemory(GetCurrentProcess(), (LPCVOID)p, b, sizeof(b), &got);
        DWORD_PTR tgt = 0;
        if (got >= 5 && b[0] == 0xE9) { INT32 rel; memcpy(&rel, b + 1, 4); tgt = (DWORD_PTR)p + 5 + rel; }
        else if (got >= 6 && b[0] == 0xFF && b[1] == 0x25) { INT32 disp; memcpy(&disp, b + 2, 4); ReadProcessMemory(GetCurrentProcess(), (LPCVOID)((BYTE*)p + 6 + disp), &tgt, sizeof(tgt), NULL); }
        LOGF("TARGET %s fn=%p head=%02x%02x%02x%02x%02x target=%p", tab[i].nm, (void*)p, b[0], b[1], b[2], b[3], b[4], (void*)tgt);
        if (!tgt) continue;
        MEMORY_BASIC_INFORMATION mbi; memset(&mbi, 0, sizeof(mbi));
        if (!VirtualQuery((LPCVOID)tgt, &mbi, sizeof(mbi))) { LOGF("TARGET   VirtualQuery failed"); continue; }
        LOGF("TARGET   region base=%p size=0x%llx state=0x%lx protect=0x%lx type=0x%lx", mbi.BaseAddress, (unsigned long long)mbi.RegionSize, (unsigned long)mbi.State, (unsigned long)mbi.Protect, (unsigned long)mbi.Type);
        BYTE buf[256]; SIZE_T g2 = 0; ReadProcessMemory(GetCurrentProcess(), (LPCVOID)tgt, buf, 64, &g2);
        if (g2) { char hx[300]; int pos = 0; for (SIZE_T k = 0; k < g2 && k < 64; k++) pos += snprintf(hx + pos, sizeof(hx) - pos, "%02x", buf[k]); LOGF("TARGET   code: %s", hx); }
    }
}

int wmain(int argc, wchar_t **argv) {
    const wchar_t *dll = NULL, *outlog = L"hookprobe_log.txt";
    int i, mods_mode = 0, versiononly = 0, delay_ms = 3000; const wchar_t *moddir = NULL;
    for (i = 1; i < argc; i++) {
        if (!wcscmp(argv[i], L"--mods") && i + 1 < argc) { mods_mode = 1; moddir = argv[++i]; }
        else if (!wcscmp(argv[i], L"--versiononly") && i + 1 < argc) { versiononly = 1; moddir = argv[++i]; }
        else if (!wcscmp(argv[i], L"--delay") && i + 1 < argc) { delay_ms = _wtoi(argv[++i]); }
        else if (!wcscmp(argv[i], L"--log") && i + 1 < argc) outlog = argv[++i];
        else if (!dll) dll = argv[i];
    }
    g_log = _wfopen(outlog, L"w");
    if (!dll) { LOGF("usage: hookprobe.exe [--mods <game client dir>] [--log file] <path-to-version.dll>"); return 2; }
    char dll_u8[1024]; w2u8(dll, dll_u8, sizeof(dll_u8));
    LOGF("hookprobe2 start pid=%lu dll=%s", GetCurrentProcessId(), dll_u8);
    {
        typedef LONG (WINAPI *t_RtlGetVersion)(OSVERSIONINFOW*);
        t_RtlGetVersion rgv = (t_RtlGetVersion)GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "RtlGetVersion");
        OSVERSIONINFOW vi; memset(&vi, 0, sizeof(vi)); vi.dwOSVersionInfoSize = sizeof(vi);
        if (rgv && rgv(&vi) == 0) LOGF("windows: %lu.%lu build=%lu", vi.dwMajorVersion, vi.dwMinorVersion, vi.dwBuildNumber);
    }

    WSADATA wsa; WSAStartup(MAKEWORD(2, 2), &wsa);
    LoadLibraryW(L"ws2_32.dll");

    if (versiononly && moddir) {
        char dir_u8[1024]; w2u8(moddir, dir_u8, sizeof(dir_u8));
        LOGF("VERSIONONLY mode dir=%s", dir_u8);
        wchar_t full[1024]; _snwprintf(full, 1024, L"%ls\\version.dll", moddir);
        SetLastError(0);
        HMODULE vm = LoadLibraryExW(full, NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
        LOGF("VERSIONONLY LoadLibraryExW(%ls) -> %p err=%lu", full, (void*)vm, (unsigned long)GetLastError());
    }
    if (mods_mode && moddir) {
        char dir_u8[1024]; w2u8(moddir, dir_u8, sizeof(dir_u8));
        LOGF("GAMEMOD mode dir=%s", dir_u8);
        SetCurrentDirectoryW(moddir);
        const wchar_t *gnames[] = { L"Top-Kart.dll", L"Network.dll" };
        for (int g = 0; g < 2; g++) {
            wchar_t full[1024];
            _snwprintf(full, 1024, L"%ls\\%ls", moddir, gnames[g]);
            SetLastError(0);
            HMODULE gm = LoadLibraryExW(full, NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
            DWORD ge = GetLastError();
            LOGF("GAMEMOD LoadLibraryExW(%ls) -> %p err=%lu", gnames[g], (void*)gm, (unsigned long)ge);
        }
    }

    HMODULE mods_before[1024]; DWORD nbmods = 0;
    take_snapshot(g_before, &g_nb, mods_before, &nbmods);
    LOGF("snapshot before: %d modules (%lu EnumProcessModules)", g_nb, (unsigned long)nbmods);

    /* baseline export print */
    const char *wsnames[] = { "connect", "WSAConnect", "send", "WSASend", "WSASendTo", "recv", "WSARecv", "closesocket", "getaddrinfo", "WSAConnectByNameW", "WSAConnectByNameA" };
    probe_exports("ws2_32.dll", wsnames, (int)(sizeof(wsnames) / sizeof(wsnames[0])));

    DWORD t0 = GetTickCount();
    SetLastError(0);
    HMODULE h = LoadLibraryExW(dll, NULL, 0);
    DWORD el = GetTickCount() - t0, le = GetLastError();
    LOGF("LoadLibraryExW(%s) -> %p err=%lu elapsed=%lums", dll_u8, (void*)h, (unsigned long)le, (unsigned long)el);
    if (!h) { LOGF("RESULT: LOAD_FAILED"); return 3; }
    LOGF("RESULT: LOAD_OK base=%p", (void*)h);

    take_snapshot(g_after, &g_na, g_mods_after, &g_nmods_after);
    LOGF("snapshot after: %d modules", g_na);
    diff_snapshots();
    probe_exports("ws2_32.dll", wsnames, (int)(sizeof(wsnames) / sizeof(wsnames[0])));
    dump_targets();

    /* dump the target module memory too */
    MODULEINFO mi; if (GetModuleInformation(GetCurrentProcess(), h, &mi, sizeof(mi))) {
        LOGF("target module base=%p size=0x%llx", mi.lpBaseOfDll, (unsigned long long)mi.SizeOfImage);
    }

    if (delay_ms < 0) delay_ms = 0; if (delay_ms > 60000) delay_ms = 60000;
    LOGF("waiting %d ms before re-check...", delay_ms);
    Sleep((DWORD)delay_ms);
    LOGF("=== after delay %d ms ===", delay_ms);
    take_snapshot(g_after, &g_na, g_mods_after, &g_nmods_after);
    LOGF("snapshot after delay: %d modules", g_na);
    diff_snapshots();
    probe_exports("ws2_32.dll", wsnames, (int)(sizeof(wsnames) / sizeof(wsnames[0])));
    dump_targets();
    connect_test();
    LOGF("hookprobe2 done");
    if (g_log) fclose(g_log);
    return 0;
}
