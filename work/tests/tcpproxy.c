// Minimal TCP relay logger for local QQSpeed client<->server traffic.
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>

#pragma comment(lib, "ws2_32.lib")

static volatile LONG g_conn_id = 0;
static CRITICAL_SECTION g_log_cs;
static FILE* g_log = NULL;

static void log_open(void) {
    g_log = fopen("C:\\Windows\\Temp\\tcpproxy.log", "a");
}
static void logf_line(const char* fmt, ...) {
    EnterCriticalSection(&g_log_cs);
    if (g_log) {
        SYSTEMTIME st; GetLocalTime(&st);
        fprintf(g_log, "%02d:%02d:%02d.%03d ", st.wHour, st.wMinute, st.wSecond, st.wMilliseconds);
        va_list ap; va_start(ap, fmt); vfprintf(g_log, fmt, ap); va_end(ap);
        fputc('\n', g_log); fflush(g_log);
    }
    LeaveCriticalSection(&g_log_cs);
}

typedef struct {
    SOCKET a, b;
    int id;
    const char* dir;
    volatile LONG* stopflag;
} relay_arg;

static DWORD WINAPI relay_thread(LPVOID p) {
    relay_arg* ra = (relay_arg*)p;
    SOCKET src = ra->a, dst = ra->b;
    const char* dir = ra->dir;
    char buf[65536];
    for (;;) {
        int n = recv(src, buf, sizeof(buf), 0);
        if (n <= 0) break;
        int shown = n > 8192 ? 8192 : n;
        char hex[16384 + 32];
        static const char* hx = "0123456789abcdef";
        for (int i = 0; i < shown; i++) {
            unsigned char c = (unsigned char)buf[i];
            hex[i*2] = hx[c >> 4]; hex[i*2+1] = hx[c & 15];
        }
        hex[shown*2] = 0;
        logf_line("[%d] %s len=%d hex=%s%s", ra->id, dir, n, hex, n > shown ? "...(truncated)" : "");
        int off = 0;
        while (off < n) {
            int w = send(dst, buf + off, n - off, 0);
            if (w <= 0) goto done;
            off += w;
        }
    }
done:
    shutdown(src, SD_BOTH); shutdown(dst, SD_BOTH);
    closesocket(src); closesocket(dst);
    free(ra);
    return 0;
}

typedef struct { SOCKET c; int id; } conn_arg;
static DWORD WINAPI conn_thread(LPVOID p) {
    conn_arg* ca = (conn_arg*)p;
    SOCKET c = ca->c; int id = ca->id; free(ca);
    SOCKET s = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    struct sockaddr_in a; ZeroMemory(&a, sizeof a);
    a.sin_family = AF_INET; a.sin_port = htons(27015); a.sin_addr.s_addr = htonl(0x7f000001UL);
    if (connect(s, (struct sockaddr*)&a, sizeof a) != 0) {
        logf_line("[%d] connect upstream failed err=%d", id, WSAGetLastError());
        closesocket(c); closesocket(s); return 0;
    }
    logf_line("[%d] connected", id);
    relay_arg* r1 = (relay_arg*)malloc(sizeof(relay_arg));
    relay_arg* r2 = (relay_arg*)malloc(sizeof(relay_arg));
    r1->a = c; r1->b = s; r1->id = id; r1->dir = "C>S";
    r2->a = s; r2->b = c; r2->id = id; r2->dir = "S>C";
    r1->stopflag = NULL; r2->stopflag = NULL;
    HANDLE h1 = CreateThread(NULL, 0, relay_thread, r1, 0, NULL);
    HANDLE h2 = CreateThread(NULL, 0, relay_thread, r2, 0, NULL);
    WaitForSingleObject(h1, INFINITE); WaitForSingleObject(h2, INFINITE);
    CloseHandle(h1); CloseHandle(h2);
    logf_line("[%d] closed", id);
    return 0;
}

int main(int argc, char** argv) {
    WSADATA wsa; WSAStartup(MAKEWORD(2,2), &wsa);
    InitializeCriticalSection(&g_log_cs);
    log_open();
    SOCKET ls = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    BOOL yes = TRUE; setsockopt(ls, SOL_SOCKET, SO_REUSEADDR, (char*)&yes, sizeof yes);
    struct sockaddr_in a; ZeroMemory(&a, sizeof a);
    a.sin_family = AF_INET; a.sin_port = htons(27025); a.sin_addr.s_addr = htonl(0x7f000001UL);
    if (bind(ls, (struct sockaddr*)&a, sizeof a) != 0) { logf_line("bind failed err=%d", WSAGetLastError()); return 1; }
    listen(ls, 64);
    logf_line("LISTEN 127.0.0.1:27025 -> 127.0.0.1:27015");
    for (;;) {
        SOCKET c = accept(ls, NULL, NULL);
        if (c == INVALID_SOCKET) { Sleep(100); continue; }
        conn_arg* ca = (conn_arg*)malloc(sizeof(conn_arg));
        ca->c = c; ca->id = (int)InterlockedIncrement(&g_conn_id);
        HANDLE h = CreateThread(NULL, 0, conn_thread, ca, 0, NULL);
        if (h) CloseHandle(h);
    }
    return 0;
}
