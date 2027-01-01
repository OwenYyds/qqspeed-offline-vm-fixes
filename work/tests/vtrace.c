#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <wchar.h>
#include <stdarg.h>
#include <winternl.h>
#include <winsock2.h>
#include "MinHook.h"

static CRITICAL_SECTION g_cs;
static int g_spoof=0, g_count=0;
typedef struct { DWORD_PTR b,e; char name[96]; } ModEnt;
static ModEnt g_mods[512]; static int g_nmods=0;
static void refresh_cache(void){
  HMODULE mods[512]; DWORD need=0; g_nmods=0;
  if(EnumProcessModules(GetCurrentProcess(),mods,sizeof(mods),&need)){
    int cnt=need/sizeof(HMODULE);
    for(int i=0;i<cnt && g_nmods<512;i++){
      MODULEINFO mi; if(GetModuleInformation(GetCurrentProcess(),mods[i],&mi,sizeof(mi))){
        g_mods[g_nmods].b=(DWORD_PTR)mi.lpBaseOfDll; g_mods[g_nmods].e=g_mods[g_nmods].b+mi.SizeOfImage;
        GetModuleBaseNameA(GetCurrentProcess(),mods[i],g_mods[g_nmods].name,96);
        g_nmods++;
      }
    }
  }
}
static void annot(DWORD_PTR a, char *out, int n){
  for(int i=0;i<g_nmods;i++){ if(a>=g_mods[i].b && a<g_mods[i].e){ _snprintf(out,n,"%s+0x%llx",g_mods[i].name,(unsigned long long)(a-g_mods[i].b)); return; } }
  _snprintf(out,n,"0x%llx",(unsigned long long)a);
}
static __thread int g_tls=0;
static void LOG(const char *fmt, ...){
  if(g_tls) return; if(g_count++>4000) return; g_tls=1;
  EnterCriticalSection(&g_cs);
  char buf[1024]; va_list ap; va_start(ap,fmt); vsnprintf(buf,sizeof(buf),fmt,ap); va_end(ap);
  printf("%s\n",buf); fflush(stdout);
  LeaveCriticalSection(&g_cs); g_tls=0;
}
#define CALLER() annot((DWORD_PTR)__builtin_return_address(0), cbuf, sizeof(cbuf))

/* ---- kernelbase hooks ---- */
typedef BOOL (WINAPI *t_IsWow64Process2)(HANDLE, USHORT*, USHORT*);
static t_IsWow64Process2 o_IsWow64Process2;
static BOOL WINAPI hk_IsWow64Process2(HANDLE h, USHORT *pm, USHORT *nm){ char cbuf[256]; CALLER(); BOOL r=o_IsWow64Process2(h,pm,nm); USHORT rp=pm?*pm:0, rn=nm?*nm:0; if(g_spoof && r && nm) *nm=0x8664; LOG("CALL IsWow64Process2 caller=%s ret=%d real pm=%04x nm=%04x -> nm=%04x",cbuf,r,rp,rn,nm?*nm:0); return r; }

typedef BOOL (WINAPI *t_IsWow64Process)(HANDLE, PBOOL);
static t_IsWow64Process o_IsWow64Process;
static BOOL WINAPI hk_IsWow64Process(HANDLE h, PBOOL pw){ char cbuf[256]; CALLER(); BOOL r=o_IsWow64Process(h,pw); LOG("CALL IsWow64Process caller=%s ret=%d val=%d",cbuf,r,pw?*pw:-1); return r; }

typedef BOOL (WINAPI *t_IsProcessorFeaturePresent)(DWORD);
static t_IsProcessorFeaturePresent o_IsProcessorFeaturePresent;
static BOOL WINAPI hk_IsProcessorFeaturePresent(DWORD f){ char cbuf[256]; CALLER(); BOOL r=o_IsProcessorFeaturePresent(f); BOOL sr=r; if(g_spoof){ if(f==21||f==41) sr=0; else if(f==13||(f>=36&&f<=40)) sr=1; } LOG("CALL IsProcessorFeaturePresent caller=%s feat=%lu real=%d ret=%d",cbuf,f,r,sr); return sr; }

typedef void (WINAPI *t_GetSystemInfo)(LPSYSTEM_INFO);
static t_GetSystemInfo o_GetSystemInfo;
static void WINAPI hk_GetSystemInfo(LPSYSTEM_INFO si){ char cbuf[256]; CALLER(); o_GetSystemInfo(si); LOG("CALL GetSystemInfo caller=%s arch=%u type=%u ncpu=%lu",cbuf,si->wProcessorArchitecture,si->dwProcessorType,si->dwNumberOfProcessors); }
static t_GetSystemInfo o_GetNativeSystemInfo;
static void WINAPI hk_GetNativeSystemInfo(LPSYSTEM_INFO si){ char cbuf[256]; CALLER(); o_GetNativeSystemInfo(si); LOG("CALL GetNativeSystemInfo caller=%s arch=%u type=%u ncpu=%lu",cbuf,si->wProcessorArchitecture,si->dwProcessorType,si->dwNumberOfProcessors); }

typedef BOOL (WINAPI *t_GetLogicalProcessorInformation)(PSYSTEM_LOGICAL_PROCESSOR_INFORMATION, PDWORD);
static t_GetLogicalProcessorInformation o_GetLogicalProcessorInformation;
static BOOL WINAPI hk_GetLogicalProcessorInformation(PSYSTEM_LOGICAL_PROCESSOR_INFORMATION b, PDWORD l){ char cbuf[256]; CALLER(); DWORD in=l?*l:0; BOOL r=o_GetLogicalProcessorInformation(b,l); LOG("CALL GetLogicalProcessorInformation caller=%s buf=%p inlen=%lu ret=%d outlen=%lu err=%lu",cbuf,b,in,r,l?*l:0,GetLastError()); return r; }

typedef HRESULT (WINAPI *t_GetMachineTypeAttributes)(USHORT, DWORD*);
static t_GetMachineTypeAttributes o_GetMachineTypeAttributes;
static HRESULT WINAPI hk_GetMachineTypeAttributes(USHORT m, DWORD *a){ char cbuf[256]; CALLER(); HRESULT hr=o_GetMachineTypeAttributes(m,a); DWORD ra=a?*a:0; DWORD sa=ra; if(g_spoof){ if(m==0x8664) sa=1; else if(m==0xaa64) sa=0; if(a) *a=sa; } LOG("CALL GetMachineTypeAttributes caller=%s machine=%04x hr=%08lx real=%lu ret=%lu",cbuf,m,hr,ra,sa); return hr; }

typedef UINT (WINAPI *t_GetSystemFirmwareTable)(DWORD, DWORD, PVOID, DWORD);
static t_GetSystemFirmwareTable o_GetSystemFirmwareTable;
static UINT WINAPI hk_GetSystemFirmwareTable(DWORD p, DWORD id, PVOID b, DWORD s){ char cbuf[256]; CALLER(); UINT r=o_GetSystemFirmwareTable(p,id,b,s); LOG("CALL GetSystemFirmwareTable caller=%s prov=%lu id=%lu buf=%p size=%lu ret=%u",cbuf,p,id,b,s,r); return r; }

typedef LONG (WINAPI *t_RegOpenKeyExA)(HKEY, LPCSTR, DWORD, REGSAM, PHKEY);
static t_RegOpenKeyExA o_RegOpenKeyExA;
static LONG WINAPI hk_RegOpenKeyExA(HKEY h, LPCSTR sub, DWORD opt, REGSAM sam, PHKEY out){ char cbuf[256]; CALLER(); LONG r=o_RegOpenKeyExA(h,sub,opt,sam,out); LOG("CALL RegOpenKeyExA caller=%s sub=%s ret=%ld",cbuf,sub?sub:"?",r); return r; }
typedef LONG (WINAPI *t_RegOpenKeyExW)(HKEY, LPCWSTR, DWORD, REGSAM, PHKEY);
static t_RegOpenKeyExW o_RegOpenKeyExW;
static LONG WINAPI hk_RegOpenKeyExW(HKEY h, LPCWSTR sub, DWORD opt, REGSAM sam, PHKEY out){ char cbuf[256], sb[512]; CALLER(); sb[0]=0; if(sub) WideCharToMultiByte(CP_UTF8,0,sub,-1,sb,512,NULL,NULL); LONG r=o_RegOpenKeyExW(h,sub,opt,sam,out); LOG("CALL RegOpenKeyExW caller=%s sub=%s ret=%ld",cbuf,sb,r); return r; }
typedef LONG (WINAPI *t_RegQueryValueExA)(HKEY, LPCSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
static t_RegQueryValueExA o_RegQueryValueExA;
static LONG WINAPI hk_RegQueryValueExA(HKEY h, LPCSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb){ char cbuf[256]; CALLER(); DWORD in=cb?*cb:0; LONG r=o_RegQueryValueExA(h,name,res,type,data,cb); LOG("CALL RegQueryValueExA caller=%s name=%s inlen=%lu ret=%ld type=%lu outlen=%lu",cbuf,name?name:"?",in,r,type?*type:0,cb?*cb:0);
  if(g_spoof && r==0 && name && strcmp(name,"ProcessorNameString")==0 && data && cb){ const char *fake="AMD64 CPU"; DWORD n=(DWORD)strlen(fake)+1; if(*cb>=n){ memcpy(data,fake,n); *cb=n; if(type) *type=REG_SZ; } else { r=ERROR_MORE_DATA; } LOG("  -> SPOOF ProcessorNameString ret=%ld len=%lu",r,cb?*cb:0); }
  return r; }
typedef LONG (WINAPI *t_RegQueryValueExW)(HKEY, LPCWSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
static t_RegQueryValueExW o_RegQueryValueExW;
static LONG WINAPI hk_RegQueryValueExW(HKEY h, LPCWSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb){ char cbuf[256], nb[256]; CALLER(); nb[0]=0; if(name) WideCharToMultiByte(CP_UTF8,0,name,-1,nb,256,NULL,NULL); LONG r=o_RegQueryValueExW(h,name,res,type,data,cb); LOG("CALL RegQueryValueExW caller=%s name=%s ret=%ld type=%lu outlen=%lu",cbuf,nb,r,type?*type:0,cb?*cb:0); return r; }

typedef HMODULE (WINAPI *t_LoadLibraryA)(LPCSTR);
static t_LoadLibraryA o_LoadLibraryA;
static HMODULE WINAPI hk_LoadLibraryA(LPCSTR n){ char cbuf[256]; CALLER(); HMODULE h=o_LoadLibraryA(n); LOG("CALL LoadLibraryA caller=%s name=%s ret=%p",cbuf,n?n:"?",h); return h; }
typedef HMODULE (WINAPI *t_LoadLibraryW)(LPCWSTR);
static t_LoadLibraryW o_LoadLibraryW;
static HMODULE WINAPI hk_LoadLibraryW(LPCWSTR n){ char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HMODULE h=o_LoadLibraryW(n); LOG("CALL LoadLibraryW caller=%s name=%s ret=%p",cbuf,nb,h); return h; }
typedef HMODULE (WINAPI *t_LoadLibraryExW)(LPCWSTR, HANDLE, DWORD);
static t_LoadLibraryExW o_LoadLibraryExW;
static HMODULE WINAPI hk_LoadLibraryExW(LPCWSTR n, HANDLE f, DWORD fl){ char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HMODULE h=o_LoadLibraryExW(n,f,fl); LOG("CALL LoadLibraryExW caller=%s name=%s flags=%lx ret=%p",cbuf,nb,fl,h); return h; }
typedef HMODULE (WINAPI *t_LoadLibraryExA)(LPCSTR, HANDLE, DWORD);
static t_LoadLibraryExA o_LoadLibraryExA;
static HMODULE WINAPI hk_LoadLibraryExA(LPCSTR n, HANDLE f, DWORD fl){ char cbuf[256]; CALLER(); HMODULE h=o_LoadLibraryExA(n,f,fl); LOG("CALL LoadLibraryExA caller=%s name=%s flags=%lx ret=%p",cbuf,n?n:"?",fl,h); return h; }

typedef FARPROC (WINAPI *t_GetProcAddress)(HMODULE, LPCSTR);
static t_GetProcAddress o_GetProcAddress;
static FARPROC WINAPI hk_GetProcAddress(HMODULE m, LPCSTR n){ char cbuf[256]; CALLER(); FARPROC r=o_GetProcAddress(m,n); if(((ULONG_PTR)n>>16)!=0) LOG("CALL GetProcAddress caller=%s mod=%p name=%s ret=%p",cbuf,m,n?n:"?",r); else LOG("CALL GetProcAddress caller=%s mod=%p ord=%lu ret=%p",cbuf,m,(ULONG_PTR)n,r); return r; }

typedef BOOL (WINAPI *t_VirtualProtect)(LPVOID, SIZE_T, DWORD, PDWORD);
static t_VirtualProtect o_VirtualProtect;
static BOOL WINAPI hk_VirtualProtect(LPVOID a, SIZE_T s, DWORD p, PDWORD o){ char cbuf[256]; CALLER(); BOOL r=o_VirtualProtect(a,s,p,o); LOG("CALL VirtualProtect caller=%s addr=%p size=%llu prot=%lx old=%lx ret=%d",cbuf,a,(unsigned long long)s,p,o?*o:0,r); return r; }

typedef BOOL (WINAPI *t_IsDebuggerPresent)(void);
static t_IsDebuggerPresent o_IsDebuggerPresent;
static BOOL WINAPI hk_IsDebuggerPresent(void){ char cbuf[256]; CALLER(); BOOL r=o_IsDebuggerPresent(); LOG("CALL IsDebuggerPresent caller=%s ret=%d",cbuf,r); return r; }
typedef BOOL (WINAPI *t_CheckRemoteDebuggerPresent)(HANDLE, PBOOL);
static t_CheckRemoteDebuggerPresent o_CheckRemoteDebuggerPresent;
static BOOL WINAPI hk_CheckRemoteDebuggerPresent(HANDLE h, PBOOL p){ char cbuf[256]; CALLER(); BOOL r=o_CheckRemoteDebuggerPresent(h,p); LOG("CALL CheckRemoteDebuggerPresent caller=%s ret=%d val=%d",cbuf,r,p?*p:-1); return r; }

typedef HANDLE (WINAPI *t_CreateFileW)(LPCWSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
static t_CreateFileW o_CreateFileW;
static HANDLE WINAPI hk_CreateFileW(LPCWSTR n, DWORD acc, DWORD sh, LPSECURITY_ATTRIBUTES sa, DWORD cd, DWORD fl, HANDLE t){ char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HANDLE h=o_CreateFileW(n,acc,sh,sa,cd,fl,t); LOG("CALL CreateFileW caller=%s path=%s acc=%lx ret=%p err=%lu",cbuf,nb,acc,h,GetLastError()); return h; }
typedef HANDLE (WINAPI *t_CreateFileA)(LPCSTR, DWORD, DWORD, LPSECURITY_ATTRIBUTES, DWORD, DWORD, HANDLE);
static t_CreateFileA o_CreateFileA;
static HANDLE WINAPI hk_CreateFileA(LPCSTR n, DWORD acc, DWORD sh, LPSECURITY_ATTRIBUTES sa, DWORD cd, DWORD fl, HANDLE t){ char cbuf[256]; CALLER(); HANDLE h=o_CreateFileA(n,acc,sh,sa,cd,fl,t); LOG("CALL CreateFileA caller=%s path=%s acc=%lx ret=%p err=%lu",cbuf,n?n:"?",acc,h,GetLastError()); return h; }

typedef HMODULE (WINAPI *t_GetModuleHandleW)(LPCWSTR);
static t_GetModuleHandleW o_GetModuleHandleW;
static HMODULE WINAPI hk_GetModuleHandleW(LPCWSTR n){ char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HMODULE h=o_GetModuleHandleW(n); LOG("CALL GetModuleHandleW caller=%s name=%s ret=%p",cbuf,n?nb:"(null)",h); return h; }
typedef HMODULE (WINAPI *t_GetModuleHandleA)(LPCSTR);
static t_GetModuleHandleA o_GetModuleHandleA;
static HMODULE WINAPI hk_GetModuleHandleA(LPCSTR n){ char cbuf[256]; CALLER(); HMODULE h=o_GetModuleHandleA(n); LOG("CALL GetModuleHandleA caller=%s name=%s ret=%p",cbuf,n?n:"(null)",h); return h; }

typedef DWORD (WINAPI *t_GetModuleFileNameW)(HMODULE, LPWSTR, DWORD);
static t_GetModuleFileNameW o_GetModuleFileNameW;
static DWORD WINAPI hk_GetModuleFileNameW(HMODULE m, LPWSTR b, DWORD s){ char cbuf[256]; CALLER(); DWORD r=o_GetModuleFileNameW(m,b,s); LOG("CALL GetModuleFileNameW caller=%s mod=%p ret=%lu",cbuf,m,r); return r; }

/* ---- ntdll hooks ---- */
typedef LONG (WINAPI *t_RtlGetVersion)(PRTL_OSVERSIONINFOW);
static t_RtlGetVersion o_RtlGetVersion;
static LONG WINAPI hk_RtlGetVersion(PRTL_OSVERSIONINFOW v){ char cbuf[256]; CALLER(); LONG r=o_RtlGetVersion(v); LOG("CALL RtlGetVersion caller=%s ret=%ld ver=%lu.%lu.%lu",cbuf,r,v?v->dwMajorVersion:0,v?v->dwMinorVersion:0,v?v->dwBuildNumber:0); return r; }

typedef NTSTATUS (WINAPI *t_NtQueryInformationProcess)(HANDLE, PROCESSINFOCLASS, PVOID, ULONG, PULONG);
static t_NtQueryInformationProcess o_NtQueryInformationProcess;
static NTSTATUS WINAPI hk_NtQueryInformationProcess(HANDLE h, PROCESSINFOCLASS c, PVOID b, ULONG l, PULONG rl){ char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryInformationProcess(h,c,b,l,rl); LOG("CALL NtQueryInformationProcess caller=%s class=%d len=%lu ret=%08lx",cbuf,(int)c,l,(unsigned long)r); return r; }

/* ---- ws2_32 hooks ---- */
typedef int (WSAAPI *t_WSAStartup)(WORD, LPWSADATA);
static t_WSAStartup o_WSAStartup;
static int WSAAPI hk_WSAStartup(WORD v, LPWSADATA d){ char cbuf[256]; CALLER(); int r=o_WSAStartup(v,d); LOG("CALL WSAStartup caller=%s ver=%x ret=%d",cbuf,v,r); return r; }
typedef SOCKET (WSAAPI *t_socket)(int,int,int);
static t_socket o_socket;
static SOCKET WSAAPI hk_socket(int af,int t,int p){ char cbuf[256]; CALLER(); SOCKET s=o_socket(af,t,p); LOG("CALL socket caller=%s af=%d type=%d proto=%d ret=%llu",cbuf,af,t,p,(unsigned long long)s); return s; }
typedef int (WSAAPI *t_connect)(SOCKET, const struct sockaddr*, int);
static t_connect o_connect;
static int WSAAPI hk_connect(SOCKET s, const struct sockaddr *n, int l){ char cbuf[256]; CALLER(); int r=o_connect(s,n,l); LOG("CALL connect caller=%s len=%d ret=%d err=%d",cbuf,l,r,WSAGetLastError()); return r; }


static BOOL CALLBACK clk_child(HWND h, LPARAM l){ wchar_t cls[64], txt[64]; GetClassNameW(h,cls,64); GetWindowTextW(h,txt,64); if(!wcscmp(cls,L"Button") && (!wcscmp(txt,L"OK")||!wcscmp(txt,L"确定"))){ PostMessageW(h,BM_CLICK,0,0); return FALSE; } return TRUE; }
static BOOL CALLBACK clk_top(HWND h, LPARAM l){ if(!IsWindowVisible(h)) return TRUE; wchar_t cls[64], txt[256]; GetClassNameW(h,cls,64); GetWindowTextW(h,txt,256); if(!wcscmp(cls,L"#32770") && (wcsstr(txt,L"version.dll")||wcsstr(txt,L"VERSION.dll"))){ LOG("CLICK dialog '%ls'",txt); PostMessageW(h,WM_COMMAND,MAKEWPARAM(IDOK,BN_CLICKED),(LPARAM)h); EnumChildWindows(h,clk_child,0); return FALSE; } return TRUE; }
static DWORD WINAPI clicker(LPVOID p){ for(int i=0;i<200;i++){ Sleep(100); if(i>=15) EnumWindows(clk_top,0); } return 0; }

static int add_hook(HMODULE mod, const char *name, void *detour, void **orig, const char *tag){
  if(!mod){ LOG("HOOK %s: module missing",name); return 0; }
  void *t=(void*)GetProcAddress(mod,name);
  if(!t){ LOG("HOOK %s: export missing",name); return 0; }
  MH_STATUS st=MH_CreateHook(t,detour,orig);
  LOG("HOOK %s at %p -> %d",name,t,(int)st);
  return st==MH_OK?1:0;
}
int wmain(int argc, wchar_t **argv){
  InitializeCriticalSection(&g_cs);
  for(int i=1;i<argc;i++){ if(!wcscmp(argv[i],L"--spoof")) g_spoof=1; }
  MH_STATUS ms=MH_Initialize(); LOG("MinHook init -> %d spoof=%d",(int)ms,g_spoof);
  HMODULE kb=GetModuleHandleW(L"kernelbase.dll"); if(!kb) kb=LoadLibraryW(L"kernelbase.dll");
  HMODULE k32=GetModuleHandleW(L"kernel32.dll"); HMODULE nt=GetModuleHandleW(L"ntdll.dll");
  HMODULE ws=LoadLibraryW(L"ws2_32.dll"); HMODULE adv=LoadLibraryW(L"advapi32.dll");
  int n=0;
  n+=add_hook(kb,"IsWow64Process2",hk_IsWow64Process2,(void**)&o_IsWow64Process2,"");
  n+=add_hook(kb,"IsWow64Process",hk_IsWow64Process,(void**)&o_IsWow64Process,"");
  n+=add_hook(kb,"IsProcessorFeaturePresent",hk_IsProcessorFeaturePresent,(void**)&o_IsProcessorFeaturePresent,"");
  n+=add_hook(kb,"GetSystemInfo",hk_GetSystemInfo,(void**)&o_GetSystemInfo,"");
  n+=add_hook(kb,"GetNativeSystemInfo",hk_GetNativeSystemInfo,(void**)&o_GetNativeSystemInfo,"");
  n+=add_hook(kb,"GetLogicalProcessorInformation",hk_GetLogicalProcessorInformation,(void**)&o_GetLogicalProcessorInformation,"");
  n+=add_hook(kb,"GetMachineTypeAttributes",hk_GetMachineTypeAttributes,(void**)&o_GetMachineTypeAttributes,"");
  n+=add_hook(kb,"GetSystemFirmwareTable",hk_GetSystemFirmwareTable,(void**)&o_GetSystemFirmwareTable,"");
  n+=add_hook(adv,"RegOpenKeyExA",hk_RegOpenKeyExA,(void**)&o_RegOpenKeyExA,"");
  n+=add_hook(adv,"RegOpenKeyExW",hk_RegOpenKeyExW,(void**)&o_RegOpenKeyExW,"");
  n+=add_hook(adv,"RegQueryValueExA",hk_RegQueryValueExA,(void**)&o_RegQueryValueExA,"");
  n+=add_hook(adv,"RegQueryValueExW",hk_RegQueryValueExW,(void**)&o_RegQueryValueExW,"");
  n+=add_hook(kb,"LoadLibraryA",hk_LoadLibraryA,(void**)&o_LoadLibraryA,"");
  n+=add_hook(kb,"LoadLibraryW",hk_LoadLibraryW,(void**)&o_LoadLibraryW,"");
  n+=add_hook(kb,"LoadLibraryExW",hk_LoadLibraryExW,(void**)&o_LoadLibraryExW,"");
  n+=add_hook(kb,"LoadLibraryExA",hk_LoadLibraryExA,(void**)&o_LoadLibraryExA,"");
  n+=add_hook(kb,"GetProcAddress",hk_GetProcAddress,(void**)&o_GetProcAddress,"");
  n+=add_hook(kb,"VirtualProtect",hk_VirtualProtect,(void**)&o_VirtualProtect,"");
  n+=add_hook(kb,"IsDebuggerPresent",hk_IsDebuggerPresent,(void**)&o_IsDebuggerPresent,"");
  n+=add_hook(kb,"CheckRemoteDebuggerPresent",hk_CheckRemoteDebuggerPresent,(void**)&o_CheckRemoteDebuggerPresent,"");
  n+=add_hook(kb,"CreateFileW",hk_CreateFileW,(void**)&o_CreateFileW,"");
  n+=add_hook(kb,"CreateFileA",hk_CreateFileA,(void**)&o_CreateFileA,"");
  n+=add_hook(kb,"GetModuleHandleW",hk_GetModuleHandleW,(void**)&o_GetModuleHandleW,"");
  n+=add_hook(kb,"GetModuleHandleA",hk_GetModuleHandleA,(void**)&o_GetModuleHandleA,"");
  n+=add_hook(nt,"RtlGetVersion",hk_RtlGetVersion,(void**)&o_RtlGetVersion,"");
  n+=add_hook(nt,"NtQueryInformationProcess",hk_NtQueryInformationProcess,(void**)&o_NtQueryInformationProcess,"");
  n+=add_hook(ws,"WSAStartup",hk_WSAStartup,(void**)&o_WSAStartup,"");
  n+=add_hook(ws,"socket",hk_socket,(void**)&o_socket,"");
  n+=add_hook(ws,"connect",hk_connect,(void**)&o_connect,"");
  refresh_cache();
  LOG("hooks created=%d cached_mods=%d",n,g_nmods);
  ms=MH_EnableHook(MH_ALL_HOOKS); LOG("hooks enabled -> %d",(int)ms);
  const wchar_t *path = (argc > 1 && argv[1][0]!=L'-') ? argv[1] : L"version.dll";
  HANDLE th=CreateThread(NULL,0,clicker,NULL,0,NULL);
  SetLastError(0);
  HMODULE h=LoadLibraryW(path); DWORD e=GetLastError();
  LOG("LoadLibraryW -> %p err=%lu",h,e);
  if(h){ Sleep(300); FreeLibrary(h); }
  LOG("vtrace done calls=%d",g_count);
  return 0;
}
