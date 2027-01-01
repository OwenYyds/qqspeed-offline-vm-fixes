#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <wchar.h>
#include <stdarg.h>
#include <winternl.h>
#include <winsock2.h>
#include "MinHook.h"

static CRITICAL_SECTION g_cs;
static int g_spoof=0, g_count=0, g_ready=0, g_s0=0, g_trap_mode=0, g_trap_armed=0;
static void *g_trap_base=0; static SIZE_T g_trap_size=0; static DWORD g_faults[2048]; static volatile LONG g_nfault=0;
typedef struct { DWORD_PTR b,e; char name[96]; } ModEnt;
static ModEnt g_mods[512]; static int g_nmods=0;
static void refresh_cache(void){
  HMODULE mods[512]; DWORD need=0; int nn=0;
  if(EnumProcessModules(GetCurrentProcess(),mods,sizeof(mods),&need)){
    int cnt=need/sizeof(HMODULE);
    for(int i=0;i<cnt && nn<512;i++){
      MODULEINFO mi; if(GetModuleInformation(GetCurrentProcess(),mods[i],&mi,sizeof(mi))){
        g_mods[nn].b=(DWORD_PTR)mi.lpBaseOfDll; g_mods[nn].e=g_mods[nn].b+mi.SizeOfImage;
        GetModuleBaseNameA(GetCurrentProcess(),mods[i],g_mods[nn].name,96);
        nn++;
      }
    }
  }
  g_nmods=nn;
}
static __thread int g_annot_busy=0;
static void annot(DWORD_PTR a, char *out, int n){
  for(int i=0;i<g_nmods;i++){ if(a>=g_mods[i].b && a<g_mods[i].e){ _snprintf(out,n,"%s+0x%llx",g_mods[i].name,(unsigned long long)(a-g_mods[i].b)); return; } }
  if(g_ready && !g_annot_busy && a>0x10000){ g_annot_busy=1; refresh_cache(); g_annot_busy=0;
    for(int i=0;i<g_nmods;i++){ if(a>=g_mods[i].b && a<g_mods[i].e){ _snprintf(out,n,"%s+0x%llx",g_mods[i].name,(unsigned long long)(a-g_mods[i].b)); return; } } }
  _snprintf(out,n,"0x%llx",(unsigned long long)a);
}
static __thread int g_tls=0;
static void LOG(const char *fmt, ...){
  if(g_tls) return; if(g_count++>20000) return; g_tls=1;
  EnterCriticalSection(&g_cs);
  char buf[1400]; va_list ap; va_start(ap,fmt); vsnprintf(buf,sizeof(buf),fmt,ap); va_end(ap);
  printf("%s\n",buf); fflush(stdout);
  LeaveCriticalSection(&g_cs); g_tls=0;
}
#define CALLER() annot((DWORD_PTR)__builtin_return_address(0), cbuf, sizeof(cbuf))

static void u2a(PUNICODE_STRING us, char *out, int n){
  if(!us || !us->Buffer){ _snprintf(out,n,"(null)"); return; }
  int len=us->Length/2; if(len<0) len=0; if(len>n/3-1) len=n/3-1;
  int j=0; for(int i=0;i<len;i++){ wchar_t c=us->Buffer[i]; if(c<32||c>126) out[j++]='?'; else out[j++]=(char)c; }
  out[j]=0;
}
static void oa2a(POBJECT_ATTRIBUTES oa, char *out, int n){
  if(!oa || !oa->ObjectName){ _snprintf(out,n,"(null)"); return; }
  char tmp[512]; u2a(oa->ObjectName,tmp,512);
  if(oa->RootDirectory) _snprintf(out,n,"<root:%p>\\%s",oa->RootDirectory,tmp); else _snprintf(out,n,"%s",tmp);
}

/* ===== kernelbase/advapi32 arch+loader hooks ===== */
typedef BOOL (WINAPI *t_IsWow64Process2)(HANDLE, USHORT*, USHORT*);
static t_IsWow64Process2 o_IsWow64Process2;
static BOOL WINAPI hk_IsWow64Process2(HANDLE h, USHORT *pm, USHORT *nm){ if(g_tls) return o_IsWow64Process2(h,pm,nm); char cbuf[256]; CALLER(); BOOL r=o_IsWow64Process2(h,pm,nm); USHORT rp=pm?*pm:0, rn=nm?*nm:0; if(g_spoof && r && nm) *nm=0x8664; LOG("CALL IsWow64Process2 caller=%s ret=%d pm=%04x nm=%04x -> %04x",cbuf,r,rp,rn,nm?*nm:0); return r; }
typedef BOOL (WINAPI *t_IsProcessorFeaturePresent)(DWORD);
static t_IsProcessorFeaturePresent o_IsProcessorFeaturePresent;
static BOOL WINAPI hk_IsProcessorFeaturePresent(DWORD f){ if(g_tls) return o_IsProcessorFeaturePresent(f); char cbuf[256]; CALLER(); BOOL r=o_IsProcessorFeaturePresent(f); LOG("CALL IsProcessorFeaturePresent caller=%s feat=%lu real=%d",cbuf,f,r); return r; }
typedef void (WINAPI *t_GetSystemInfo)(LPSYSTEM_INFO);
static t_GetSystemInfo o_GetSystemInfo, o_GetNativeSystemInfo;
static void WINAPI hk_GetSystemInfo(LPSYSTEM_INFO si){ if(g_tls){ o_GetSystemInfo(si); return; } char cbuf[256]; CALLER(); o_GetSystemInfo(si); LOG("CALL GetSystemInfo caller=%s arch=%u type=%u ncpu=%lu",cbuf,si->wProcessorArchitecture,si->dwProcessorType,si->dwNumberOfProcessors); }
static void WINAPI hk_GetNativeSystemInfo(LPSYSTEM_INFO si){ if(g_tls){ o_GetNativeSystemInfo(si); return; } char cbuf[256]; CALLER(); o_GetNativeSystemInfo(si); LOG("CALL GetNativeSystemInfo caller=%s arch=%u type=%u ncpu=%lu",cbuf,si->wProcessorArchitecture,si->dwProcessorType,si->dwNumberOfProcessors); }
typedef HMODULE (WINAPI *t_LoadLibraryW)(LPCWSTR);
static t_LoadLibraryW o_LoadLibraryW;
static HMODULE WINAPI hk_LoadLibraryW(LPCWSTR n){ if(g_tls) return o_LoadLibraryW(n); char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HMODULE h=o_LoadLibraryW(n); LOG("CALL LoadLibraryW caller=%s name=%s ret=%p err=%lu",cbuf,nb,h,GetLastError()); return h; }
typedef HMODULE (WINAPI *t_LoadLibraryExW)(LPCWSTR, HANDLE, DWORD);
static t_LoadLibraryExW o_LoadLibraryExW;
static HMODULE WINAPI hk_LoadLibraryExW(LPCWSTR n, HANDLE f, DWORD fl){ if(g_tls) return o_LoadLibraryExW(n,f,fl); char cbuf[256], nb[512]; CALLER(); nb[0]=0; if(n) WideCharToMultiByte(CP_UTF8,0,n,-1,nb,512,NULL,NULL); HMODULE h=o_LoadLibraryExW(n,f,fl); LOG("CALL LoadLibraryExW caller=%s name=%s flags=%lx ret=%p",cbuf,nb,fl,h); return h; }
typedef FARPROC (WINAPI *t_GetProcAddress)(HMODULE, LPCSTR);
static t_GetProcAddress o_GetProcAddress;
static FARPROC WINAPI hk_GetProcAddress(HMODULE m, LPCSTR n){ if(g_tls) return o_GetProcAddress(m,n); char cbuf[256]; CALLER(); FARPROC r=o_GetProcAddress(m,n); if(((ULONG_PTR)n>>16)!=0) LOG("CALL GetProcAddress caller=%s mod=%p name=%s ret=%p",cbuf,m,n?n:"?",r); else LOG("CALL GetProcAddress caller=%s mod=%p ord=%lu ret=%p",cbuf,m,(ULONG_PTR)n,r); return r; }
typedef BOOL (WINAPI *t_VirtualProtect)(LPVOID, SIZE_T, DWORD, PDWORD);
static t_VirtualProtect o_VirtualProtect;
static BOOL WINAPI hk_VirtualProtect(LPVOID a, SIZE_T s, DWORD p, PDWORD o){ if(g_tls) return o_VirtualProtect(a,s,p,o); char cbuf[256]; CALLER(); BOOL r=o_VirtualProtect(a,s,p,o); LOG("CALL VirtualProtect caller=%s addr=%p size=%llu prot=%lx old=%lx ret=%d",cbuf,a,(unsigned long long)s,p,o?*o:0,r); return r; }
typedef LONG (WINAPI *t_RegOpenKeyExA)(HKEY, LPCSTR, DWORD, REGSAM, PHKEY);
static t_RegOpenKeyExA o_RegOpenKeyExA;
static LONG WINAPI hk_RegOpenKeyExA(HKEY h, LPCSTR sub, DWORD opt, REGSAM sam, PHKEY out){ if(g_tls) return o_RegOpenKeyExA(h,sub,opt,sam,out); char cbuf[256]; CALLER(); LONG r=o_RegOpenKeyExA(h,sub,opt,sam,out); LOG("CALL RegOpenKeyExA caller=%s sub=%s ret=%ld",cbuf,sub?sub:"?",r); return r; }
typedef LONG (WINAPI *t_RegQueryValueExA)(HKEY, LPCSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
static t_RegQueryValueExA o_RegQueryValueExA;
static LONG WINAPI hk_RegQueryValueExA(HKEY h, LPCSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb){ if(g_tls) return o_RegQueryValueExA(h,name,res,type,data,cb); char cbuf[256]; CALLER(); DWORD in=cb?*cb:0; LONG r=o_RegQueryValueExA(h,name,res,type,data,cb); LOG("CALL RegQueryValueExA caller=%s name=%s in=%lu ret=%ld type=%lu out=%lu",cbuf,name?name:"?",in,r,type?*type:0,cb?*cb:0); return r; }
typedef LONG (WINAPI *t_RegQueryValueExW)(HKEY, LPCWSTR, LPDWORD, LPDWORD, LPBYTE, LPDWORD);
static t_RegQueryValueExW o_RegQueryValueExW;
static LONG WINAPI hk_RegQueryValueExW(HKEY h, LPCWSTR name, LPDWORD res, LPDWORD type, LPBYTE data, LPDWORD cb){ if(g_tls) return o_RegQueryValueExW(h,name,res,type,data,cb); char cbuf[256], nb[256]; CALLER(); nb[0]=0; if(name) WideCharToMultiByte(CP_UTF8,0,name,-1,nb,256,NULL,NULL); LONG r=o_RegQueryValueExW(h,name,res,type,data,cb); LOG("CALL RegQueryValueExW caller=%s name=%s ret=%ld type=%lu out=%lu",cbuf,nb,r,type?*type:0,cb?*cb:0); return r; }

/* ===== ntdll hooks ===== */
typedef LONG (WINAPI *t_RtlGetVersion)(PRTL_OSVERSIONINFOW);
static t_RtlGetVersion o_RtlGetVersion;
static LONG WINAPI hk_RtlGetVersion(PRTL_OSVERSIONINFOW v){ if(g_tls) return o_RtlGetVersion(v); char cbuf[256]; CALLER(); LONG r=o_RtlGetVersion(v); LOG("CALL RtlGetVersion caller=%s ret=%ld ver=%lu.%lu.%lu",cbuf,r,v?v->dwMajorVersion:0,v?v->dwMinorVersion:0,v?v->dwBuildNumber:0); return r; }

typedef NTSTATUS (WINAPI *t_NtQueryInformationProcess)(HANDLE, ULONG, PVOID, ULONG, PULONG);
static t_NtQueryInformationProcess o_NtQueryInformationProcess;
static NTSTATUS WINAPI hk_NtQueryInformationProcess(HANDLE h, ULONG c, PVOID b, ULONG l, PULONG rl){ if(g_tls) return o_NtQueryInformationProcess(h,c,b,l,rl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryInformationProcess(h,c,b,l,rl); LOG("CALL NtQueryInformationProcess caller=%s class=%lu len=%lu ret=%08lx",cbuf,c,l,(unsigned long)r); return r; }

typedef NTSTATUS (WINAPI *t_NtQuerySystemInformation)(ULONG, PVOID, ULONG, PULONG);
static t_NtQuerySystemInformation o_NtQuerySystemInformation;
static NTSTATUS WINAPI hk_NtQuerySystemInformation(ULONG c, PVOID b, ULONG l, PULONG rl){ if(g_tls) return o_NtQuerySystemInformation(c,b,l,rl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQuerySystemInformation(c,b,l,rl); LOG("CALL NtQuerySystemInformation caller=%s class=%lu len=%lu ret=%08lx outlen=%lu",cbuf,c,l,(unsigned long)r,rl?*rl:0); return r; }

typedef NTSTATUS (WINAPI *t_NtOpenFile)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES, PIO_STATUS_BLOCK, ULONG, ULONG);
static t_NtOpenFile o_NtOpenFile;
static NTSTATUS WINAPI hk_NtOpenFile(PHANDLE fh, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa, PIO_STATUS_BLOCK io, ULONG sh, ULONG opt){ if(g_tls) return o_NtOpenFile(fh,acc,oa,io,sh,opt); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtOpenFile(fh,acc,oa,io,sh,opt); LOG("CALL NtOpenFile caller=%s path=%s acc=%lx opt=%lx ret=%08lx",cbuf,nb,acc,opt,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtCreateFile)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES, PIO_STATUS_BLOCK, PLARGE_INTEGER, ULONG, ULONG, ULONG, ULONG, PVOID, ULONG);
static t_NtCreateFile o_NtCreateFile;
static NTSTATUS WINAPI hk_NtCreateFile(PHANDLE fh, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa, PIO_STATUS_BLOCK io, PLARGE_INTEGER as, ULONG fa, ULONG sh, ULONG cd, ULONG opt, PVOID ea, ULONG eal){ if(g_tls) return o_NtCreateFile(fh,acc,oa,io,as,fa,sh,cd,opt,ea,eal); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtCreateFile(fh,acc,oa,io,as,fa,sh,cd,opt,ea,eal); LOG("CALL NtCreateFile caller=%s path=%s acc=%lx cd=%lx opt=%lx ret=%08lx",cbuf,nb,acc,cd,opt,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryAttributesFile)(POBJECT_ATTRIBUTES, PVOID);
static t_NtQueryAttributesFile o_NtQueryAttributesFile;
static NTSTATUS WINAPI hk_NtQueryAttributesFile(POBJECT_ATTRIBUTES oa, PVOID info){ if(g_tls) return o_NtQueryAttributesFile(oa,info); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtQueryAttributesFile(oa,info); LOG("CALL NtQueryAttributesFile caller=%s path=%s ret=%08lx",cbuf,nb,(unsigned long)r); return r; }

typedef NTSTATUS (WINAPI *t_NtOpenKey)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES);
static t_NtOpenKey o_NtOpenKey;
static NTSTATUS WINAPI hk_NtOpenKey(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa){ if(g_tls) return o_NtOpenKey(h,acc,oa); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtOpenKey(h,acc,oa); LOG("CALL NtOpenKey caller=%s key=%s acc=%lx ret=%08lx",cbuf,nb,acc,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryValueKey)(HANDLE, PUNICODE_STRING, ULONG, PVOID, ULONG, PULONG);
static t_NtQueryValueKey o_NtQueryValueKey;
static NTSTATUS WINAPI hk_NtQueryValueKey(HANDLE h, PUNICODE_STRING vn, ULONG cls, PVOID buf, ULONG len, PULONG rl){ if(g_tls) return o_NtQueryValueKey(h,vn,cls,buf,len,rl); char cbuf[256], nb[256]; CALLER(); u2a(vn,nb,256); NTSTATUS r=o_NtQueryValueKey(h,vn,cls,buf,len,rl); LOG("CALL NtQueryValueKey caller=%s name=%s cls=%lu len=%lu ret=%08lx outlen=%lu",cbuf,nb,cls,len,(unsigned long)r,rl?*rl:0); return r; }

typedef NTSTATUS (WINAPI *t_NtQueryVirtualMemory)(HANDLE, PVOID, ULONG, PVOID, SIZE_T, PSIZE_T);
static t_NtQueryVirtualMemory o_NtQueryVirtualMemory;
static NTSTATUS WINAPI hk_NtQueryVirtualMemory(HANDLE h, PVOID a, ULONG cls, PVOID b, SIZE_T l, PSIZE_T rl){ if(g_tls) return o_NtQueryVirtualMemory(h,a,cls,b,l,rl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryVirtualMemory(h,a,cls,b,l,rl); LOG("CALL NtQueryVirtualMemory caller=%s addr=%p cls=%lu len=%llu ret=%08lx out=%llu",cbuf,a,cls,(unsigned long long)l,(unsigned long)r,rl?(unsigned long long)*rl:0); return r; }
typedef NTSTATUS (WINAPI *t_NtProtectVirtualMemory)(HANDLE, PVOID*, PSIZE_T, ULONG, PULONG);
static t_NtProtectVirtualMemory o_NtProtectVirtualMemory;
static NTSTATUS WINAPI hk_NtProtectVirtualMemory(HANDLE h, PVOID *a, PSIZE_T s, ULONG p, PULONG o){ if(g_tls) return o_NtProtectVirtualMemory(h,a,s,p,o); char cbuf[256]; CALLER(); PVOID ra=a?*a:0; SIZE_T rs=s?*s:0; NTSTATUS r=o_NtProtectVirtualMemory(h,a,s,p,o); LOG("CALL NtProtectVirtualMemory caller=%s addr=%p size=%llu prot=%lx ret=%08lx old=%lx",cbuf,ra,(unsigned long long)rs,p,(unsigned long)r,o?*o:0); return r; }
typedef NTSTATUS (WINAPI *t_NtAllocateVirtualMemory)(HANDLE, PVOID*, ULONG_PTR, PSIZE_T, ULONG, ULONG);
static t_NtAllocateVirtualMemory o_NtAllocateVirtualMemory;
static NTSTATUS WINAPI hk_NtAllocateVirtualMemory(HANDLE h, PVOID *a, ULONG_PTR z, PSIZE_T s, ULONG t, ULONG p){ if(g_tls) return o_NtAllocateVirtualMemory(h,a,z,s,t,p); char cbuf[256]; CALLER(); SIZE_T rs=s?*s:0; NTSTATUS r=o_NtAllocateVirtualMemory(h,a,z,s,t,p); LOG("CALL NtAllocateVirtualMemory caller=%s size=%llu type=%lx prot=%lx ret=%08lx addr=%p",cbuf,(unsigned long long)rs,t,p,(unsigned long)r,a?*a:0); return r; }
typedef NTSTATUS (WINAPI *t_NtFreeVirtualMemory)(HANDLE, PVOID*, PSIZE_T, ULONG);
static t_NtFreeVirtualMemory o_NtFreeVirtualMemory;
static NTSTATUS WINAPI hk_NtFreeVirtualMemory(HANDLE h, PVOID *a, PSIZE_T s, ULONG t){ if(g_tls) return o_NtFreeVirtualMemory(h,a,s,t); char cbuf[256]; CALLER(); NTSTATUS r=o_NtFreeVirtualMemory(h,a,s,t); LOG("CALL NtFreeVirtualMemory caller=%s addr=%p type=%lx ret=%08lx",cbuf,a?*a:0,t,(unsigned long)r); return r; }


static LONG CALLBACK trap_veh(EXCEPTION_POINTERS *ep){
  if(ep && ep->ExceptionRecord && ep->ExceptionRecord->ExceptionCode==STATUS_ACCESS_VIOLATION && g_trap_armed){
    void *addr=(void*)ep->ExceptionRecord->ExceptionInformation[1];
    if((char*)addr >= (char*)g_trap_base && (char*)addr < (char*)g_trap_base+g_trap_size){
      DWORD off=(DWORD)((char*)addr-(char*)g_trap_base);
      LONG idx=InterlockedIncrement(&g_nfault)-1;
      if(idx>=0 && idx<2048) g_faults[idx]=off;
      void *pb=(void*)((ULONG_PTR)addr & ~(ULONG_PTR)0xFFF); SIZE_T ps=0x1000; ULONG oldp=0;
      o_NtProtectVirtualMemory(GetCurrentProcess(),&pb,&ps,PAGE_READWRITE,&oldp);
      return EXCEPTION_CONTINUE_EXECUTION;
    }
  }
  return EXCEPTION_CONTINUE_SEARCH;
}
static void save_exports(void *base, const char *path){
  unsigned char *mb=(unsigned char*)base; DWORD mf=*(DWORD*)(mb+0x3c); DWORD exp_rva=*(DWORD*)(mb+mf+24+112);
  IMAGE_EXPORT_DIRECTORY *ed=(IMAGE_EXPORT_DIRECTORY*)(mb+exp_rva);
  DWORD *funcs=(DWORD*)(mb+ed->AddressOfFunctions); DWORD *names=(DWORD*)(mb+ed->AddressOfNames); WORD *ords=(WORD*)(mb+ed->AddressOfNameOrdinals);
  FILE *f=fopen(path,"w"); if(!f) return;
  for(DWORD i=0;i<ed->NumberOfNames;i++){ fprintf(f,"%s,%lx\n",(char*)(mb+names[i]),(unsigned long)funcs[ords[i]]); }
  fclose(f);
}

static void pe_brief(void *base, const char *tag){
  unsigned char *p=(unsigned char*)base;
  if(!p || p[0]!='M' || p[1]!='Z'){ LOG("PE %s base=%p not MZ",tag,base); return; }
  DWORD lfanew=*(DWORD*)(p+0x3c);
  unsigned char *nt=p+lfanew;
  WORD mach=*(WORD*)(nt+4); WORD nsec=*(WORD*)(nt+6);
  WORD optmagic=*(WORD*)(nt+24);
  DWORD sizeimg=*(DWORD*)(nt+24+56);
  DWORD exp_rva=*(DWORD*)(nt+24+112); DWORD exp_size=*(DWORD*)(nt+24+116);
  LOG("PE %s base=%p machine=%04x nsec=%u optmagic=%04x sizeimg=%lx exp_rva=%lx exp_size=%lx",tag,base,mach,nsec,optmagic,sizeimg,exp_rva,exp_size);
  if(exp_rva){
    IMAGE_EXPORT_DIRECTORY *ed=(IMAGE_EXPORT_DIRECTORY*)(p+exp_rva);
    LOG("  export nfuncs=%lu nnames=%lu addrtab=%lx nametab=%lx ordtab=%lx",(unsigned long)ed->NumberOfFunctions,(unsigned long)ed->NumberOfNames,(unsigned long)ed->AddressOfFunctions,(unsigned long)ed->AddressOfNames,(unsigned long)ed->AddressOfNameOrdinals);
    DWORD *funcs=(DWORD*)(p+ed->AddressOfFunctions); DWORD *names=(DWORD*)(p+ed->AddressOfNames); WORD *ords=(WORD*)(p+ed->AddressOfNameOrdinals);
    const char *want[]={"NtOpenSection","NtMapViewOfSection","NtProtectVirtualMemory","NtRaiseHardError","NtQueryInformationProcess",NULL};
    for(int w=0;want[w];w++){
      for(DWORD i=0;i<ed->NumberOfNames;i++){ const char *nm=(const char*)(p+names[i]); if(strcmp(nm,want[w])==0){ DWORD rva=funcs[ords[i]]; unsigned char *fn=p+rva; char hx[128]; int k=0; for(int j=0;j<24;j++) k+=_snprintf(hx+k,sizeof(hx)-k,"%02x ",fn[j]); LOG("  %s rva=%lx bytes=%s",nm,(unsigned long)rva,hx); break; } }
    }
  }
  if(nsec && nsec<32){ IMAGE_SECTION_HEADER *sh=IMAGE_FIRST_SECTION((IMAGE_NT_HEADERS*)nt); for(int i=0;i<nsec && i<16;i++){ char nm[9]; memcpy(nm,sh[i].Name,8); nm[8]=0; LOG("  sec %s va=%lx vs=%lx raw=%lx rsz=%lx ch=%lx",nm,(unsigned long)sh[i].VirtualAddress,(unsigned long)sh[i].Misc.VirtualSize,(unsigned long)sh[i].PointerToRawData,(unsigned long)sh[i].SizeOfRawData,(unsigned long)sh[i].Characteristics); } }
}

typedef NTSTATUS (WINAPI *t_NtMapViewOfSection)(HANDLE, HANDLE, PVOID*, ULONG_PTR, SIZE_T, PLARGE_INTEGER, PSIZE_T, ULONG, ULONG, ULONG);
static t_NtMapViewOfSection o_NtMapViewOfSection;
static NTSTATUS WINAPI hk_NtMapViewOfSection(HANDLE s, HANDLE p, PVOID *b, ULONG_PTR z, SIZE_T cs, PLARGE_INTEGER off, PSIZE_T vs, ULONG inh, ULONG at, ULONG pt){ if(g_tls) return o_NtMapViewOfSection(s,p,b,z,cs,off,vs,inh,at,pt); char cbuf[256]; CALLER(); NTSTATUS r=o_NtMapViewOfSection(s,p,b,z,cs,off,vs,inh,at,pt); LOG("CALL NtMapViewOfSection caller=%s sec=%p base=%p ret=%08lx",cbuf,s,b?*b:0,(unsigned long)r); if((r==0 || r==0x40000003) && b && *b){ pe_brief(*b,"map"); if(g_trap_mode && !g_trap_armed){ unsigned char *mb=(unsigned char*)*b; DWORD mf=*(DWORD*)(mb+0x3c); DWORD si=*(DWORD*)(mb+mf+24+56); if(si==0x443000){ g_trap_base=*b; g_trap_size=si; save_exports(*b,"C:\\Windows\\Temp\\ntdll_exports.txt"); void *pb=*b; SIZE_T ps=si; ULONG oldp=0; NTSTATUS ts=o_NtProtectVirtualMemory(GetCurrentProcess(),&pb,&ps,PAGE_NOACCESS,&oldp); g_trap_armed=1; LOG("TRAP armed base=%p size=%lx protect_st=%08lx",*b,(unsigned long)si,(unsigned long)ts); } } } if(g_s0 && r==0x40000003){ LOG("  -> force status 0"); r=0; } return r; }
typedef NTSTATUS (WINAPI *t_NtUnmapViewOfSection)(HANDLE, PVOID);
static t_NtUnmapViewOfSection o_NtUnmapViewOfSection;
static NTSTATUS WINAPI hk_NtUnmapViewOfSection(HANDLE p, PVOID b){ if(g_tls) return o_NtUnmapViewOfSection(p,b); char cbuf[256]; CALLER(); NTSTATUS r=o_NtUnmapViewOfSection(p,b); LOG("CALL NtUnmapViewOfSection caller=%s base=%p ret=%08lx",cbuf,b,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtCreateSection)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES, PLARGE_INTEGER, ULONG, ULONG, HANDLE);
static t_NtCreateSection o_NtCreateSection;
static NTSTATUS WINAPI hk_NtCreateSection(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa, PLARGE_INTEGER sz, ULONG pr, ULONG at, HANDLE f){ if(g_tls) return o_NtCreateSection(h,acc,oa,sz,pr,at,f); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtCreateSection(h,acc,oa,sz,pr,at,f); LOG("CALL NtCreateSection caller=%s path=%s acc=%lx prot=%lx at=%lx ret=%08lx h=%p",cbuf,nb,acc,pr,at,(unsigned long)r,h?*h:0); return r; }
typedef NTSTATUS (WINAPI *t_NtOpenSection)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES);
static t_NtOpenSection o_NtOpenSection;
static NTSTATUS WINAPI hk_NtOpenSection(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa){ if(g_tls) return o_NtOpenSection(h,acc,oa); char cbuf[256], nb[768]; CALLER(); oa2a(oa,nb,768); NTSTATUS r=o_NtOpenSection(h,acc,oa); LOG("CALL NtOpenSection caller=%s name=%s acc=%lx ret=%08lx",cbuf,nb,acc,(unsigned long)r); return r; }

typedef NTSTATUS (WINAPI *t_NtDelayExecution)(BOOLEAN, PLARGE_INTEGER);
static t_NtDelayExecution o_NtDelayExecution;
static NTSTATUS WINAPI hk_NtDelayExecution(BOOLEAN a, PLARGE_INTEGER i){ if(g_tls) return o_NtDelayExecution(a,i); char cbuf[256]; CALLER(); NTSTATUS r=o_NtDelayExecution(a,i); LOG("CALL NtDelayExecution caller=%s alert=%d interval=%lld ret=%08lx",cbuf,a,i?(long long)i->QuadPart:0,(unsigned long)r); return r; }

typedef NTSTATUS (WINAPI *t_NtRaiseHardError)(NTSTATUS, ULONG, ULONG, PULONG_PTR, ULONG, PULONG);
static t_NtRaiseHardError o_NtRaiseHardError;
static void u2u8(PUNICODE_STRING us, char *out, int n){
  out[0]=0;
  if(!us || !us->Buffer){ _snprintf(out,n,"(null)"); return; }
  int len=us->Length/2; if(len<0) len=0; if(len>2000) len=2000;
  int w=WideCharToMultiByte(CP_UTF8,0,us->Buffer,len,out,n-1,NULL,NULL);
  if(w<=0) out[0]=0; else out[w]=0;
}
static NTSTATUS WINAPI hk_NtRaiseHardError(NTSTATUS st, ULONG np, ULONG mask, PULONG_PTR params, ULONG opt, PULONG resp){
  if(g_tls) return o_NtRaiseHardError(st,np,mask,params,opt,resp);
  char cbuf[256]; CALLER();
  LOG("CALL NtRaiseHardError caller=%s status=%08lx np=%lu mask=%lx opt=%lx params=%p resp=%p",cbuf,(unsigned long)st,np,mask,opt,(void*)params,(void*)resp);
  if(params){
    for(ULONG i=0;i<np && i<8;i++){
      if(mask & (1u<<i)){
        PUNICODE_STRING us=(PUNICODE_STRING)params[i];
        char u8[2048]; u2u8(us,u8,sizeof u8);
        LOG("  HRE param[%lu] US ptr=%p len=%u max=%u text_utf8=[%s]",i,(void*)us,us?us->Length:0,us?us->MaximumLength:0,u8);
        if(us && us->Buffer && us->Length>0 && us->Length<4096){
          char hx[1100]; int k=0; int nb=us->Length; if(nb>512) nb=512; unsigned char *p=(unsigned char*)us->Buffer;
          for(int j=0;j<nb && k<1040;j++) k+=_snprintf(hx+k,sizeof(hx)-k,"%02x",p[j]);
          hx[k]=0; LOG("  HRE param[%lu] bufhex=%s",i,hx);
        }
      } else {
        LOG("  HRE param[%lu] val=%p (%llu)",i,(void*)params[i],(unsigned long long)params[i]);
      }
    }
  }
  if(resp) *resp=0;
  return 0;
}
typedef NTSTATUS (WINAPI *t_NtTerminateProcess)(HANDLE, NTSTATUS);
static t_NtTerminateProcess o_NtTerminateProcess;
static NTSTATUS WINAPI hk_NtTerminateProcess(HANDLE h, NTSTATUS st){ if(g_tls) return o_NtTerminateProcess(h,st); char cbuf[256]; CALLER(); LOG("CALL NtTerminateProcess caller=%s handle=%p status=%08lx",cbuf,h,(unsigned long)st); return o_NtTerminateProcess(h,st); }

typedef NTSTATUS (WINAPI *t_NtDeviceIoControlFile)(HANDLE, HANDLE, PVOID, PVOID, PIO_STATUS_BLOCK, ULONG, PVOID, ULONG, PVOID, ULONG);
static t_NtDeviceIoControlFile o_NtDeviceIoControlFile;
static NTSTATUS WINAPI hk_NtDeviceIoControlFile(HANDLE f, HANDLE e, PVOID a1, PVOID a2, PIO_STATUS_BLOCK io, ULONG code, PVOID in, ULONG inl, PVOID out, ULONG outl){ if(g_tls) return o_NtDeviceIoControlFile(f,e,a1,a2,io,code,in,inl,out,outl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtDeviceIoControlFile(f,e,a1,a2,io,code,in,inl,out,outl); LOG("CALL NtDeviceIoControlFile caller=%s handle=%p code=%08lx in=%lu out=%lu ret=%08lx",cbuf,f,code,inl,outl,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryInformationThread)(HANDLE, ULONG, PVOID, ULONG, PULONG);
static t_NtQueryInformationThread o_NtQueryInformationThread;
static NTSTATUS WINAPI hk_NtQueryInformationThread(HANDLE h, ULONG c, PVOID b, ULONG l, PULONG rl){ if(g_tls) return o_NtQueryInformationThread(h,c,b,l,rl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryInformationThread(h,c,b,l,rl); LOG("CALL NtQueryInformationThread caller=%s class=%lu len=%lu ret=%08lx",cbuf,c,l,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtSetInformationThread)(HANDLE, ULONG, PVOID, ULONG);
static t_NtSetInformationThread o_NtSetInformationThread;
static NTSTATUS WINAPI hk_NtSetInformationThread(HANDLE h, ULONG c, PVOID b, ULONG l){ if(g_tls) return o_NtSetInformationThread(h,c,b,l); char cbuf[256]; CALLER(); NTSTATUS r=o_NtSetInformationThread(h,c,b,l); LOG("CALL NtSetInformationThread caller=%s class=%lu len=%lu ret=%08lx",cbuf,c,l,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryObject)(HANDLE, ULONG, PVOID, ULONG, PULONG);
static t_NtQueryObject o_NtQueryObject;
static NTSTATUS WINAPI hk_NtQueryObject(HANDLE h, ULONG c, PVOID b, ULONG l, PULONG rl){ if(g_tls) return o_NtQueryObject(h,c,b,l,rl); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryObject(h,c,b,l,rl); LOG("CALL NtQueryObject caller=%s handle=%p class=%lu len=%lu ret=%08lx",cbuf,h,c,l,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtOpenProcess)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES, PVOID);
static t_NtOpenProcess o_NtOpenProcess;
static NTSTATUS WINAPI hk_NtOpenProcess(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa, PVOID cid){ if(g_tls) return o_NtOpenProcess(h,acc,oa,cid); char cbuf[256], nb[512]; CALLER(); oa2a(oa,nb,512); NTSTATUS r=o_NtOpenProcess(h,acc,oa,cid); LOG("CALL NtOpenProcess caller=%s oa=%s acc=%lx ret=%08lx",cbuf,nb,acc,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryPerformanceCounter)(PLARGE_INTEGER, PLARGE_INTEGER);
static t_NtQueryPerformanceCounter o_NtQueryPerformanceCounter;
static NTSTATUS WINAPI hk_NtQueryPerformanceCounter(PLARGE_INTEGER c, PLARGE_INTEGER f){ if(g_tls) return o_NtQueryPerformanceCounter(c,f); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQueryPerformanceCounter(c,f); LOG("CALL NtQueryPerformanceCounter caller=%s ret=%08lx",cbuf,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQuerySystemTime)(PLARGE_INTEGER);
static t_NtQuerySystemTime o_NtQuerySystemTime;
static NTSTATUS WINAPI hk_NtQuerySystemTime(PLARGE_INTEGER t){ if(g_tls) return o_NtQuerySystemTime(t); char cbuf[256]; CALLER(); NTSTATUS r=o_NtQuerySystemTime(t); LOG("CALL NtQuerySystemTime caller=%s ret=%08lx",cbuf,(unsigned long)r); return r; }

typedef NTSTATUS (WINAPI *t_LdrLoadDll)(PWSTR, PULONG, PUNICODE_STRING, PHANDLE);
static t_LdrLoadDll o_LdrLoadDll;
static NTSTATUS WINAPI hk_LdrLoadDll(PWSTR path, PULONG flags, PUNICODE_STRING name, PHANDLE h){ if(g_tls) return o_LdrLoadDll(path,flags,name,h); char cbuf[256], nb[512]; CALLER(); u2a(name,nb,512); NTSTATUS r=o_LdrLoadDll(path,flags,name,h); LOG("CALL LdrLoadDll caller=%s name=%s flags=%lx ret=%08lx h=%p",cbuf,nb,flags?*flags:0,(unsigned long)r,h?*h:0); return r; }
typedef NTSTATUS (WINAPI *t_LdrGetProcedureAddress)(HMODULE, PANSI_STRING, ULONG, PVOID*);
static t_LdrGetProcedureAddress o_LdrGetProcedureAddress;
static NTSTATUS WINAPI hk_LdrGetProcedureAddress(HMODULE m, PANSI_STRING an, ULONG ord, PVOID *out){ if(g_tls) return o_LdrGetProcedureAddress(m,an,ord,out); char cbuf[256], nb[256]; CALLER(); nb[0]=0; if(an && an->Buffer){ int len=an->Length; if(len>250) len=250; for(int i=0;i<len;i++){ char c=an->Buffer[i]; nb[i]=(c>=32&&c<127)?c:'?'; } nb[len]=0; } NTSTATUS r=o_LdrGetProcedureAddress(m,an,ord,out); LOG("CALL LdrGetProcedureAddress caller=%s mod=%p name=%s ord=%lu ret=%08lx out=%p",cbuf,m,nb,ord,(unsigned long)r,out?*out:0); return r; }
typedef NTSTATUS (WINAPI *t_LdrGetDllHandle)(PWSTR, PULONG, PUNICODE_STRING, PHANDLE);
static t_LdrGetDllHandle o_LdrGetDllHandle;
static NTSTATUS WINAPI hk_LdrGetDllHandle(PWSTR path, PULONG flags, PUNICODE_STRING name, PHANDLE h){ if(g_tls) return o_LdrGetDllHandle(path,flags,name,h); char cbuf[256], nb[512]; CALLER(); u2a(name,nb,512); NTSTATUS r=o_LdrGetDllHandle(path,flags,name,h); LOG("CALL LdrGetDllHandle caller=%s name=%s ret=%08lx h=%p",cbuf,nb,(unsigned long)r,h?*h:0); return r; }

typedef PVOID (WINAPI *t_RtlAddVectoredExceptionHandler)(ULONG, PVOID);
static t_RtlAddVectoredExceptionHandler o_RtlAddVectoredExceptionHandler;
static PVOID WINAPI hk_RtlAddVectoredExceptionHandler(ULONG first, PVOID h){ if(g_tls) return o_RtlAddVectoredExceptionHandler(first,h); char cbuf[256]; CALLER(); PVOID r=o_RtlAddVectoredExceptionHandler(first,h); LOG("CALL RtlAddVectoredExceptionHandler caller=%s first=%lu handler=%p ret=%p",cbuf,first,h,r); return r; }
typedef ULONG (WINAPI *t_RtlRemoveVectoredExceptionHandler)(PVOID);
static t_RtlRemoveVectoredExceptionHandler o_RtlRemoveVectoredExceptionHandler;
static ULONG WINAPI hk_RtlRemoveVectoredExceptionHandler(PVOID h){ if(g_tls) return o_RtlRemoveVectoredExceptionHandler(h); char cbuf[256]; CALLER(); ULONG r=o_RtlRemoveVectoredExceptionHandler(h); LOG("CALL RtlRemoveVectoredExceptionHandler caller=%s handler=%p ret=%lu",cbuf,h,r); return r; }
typedef LONG (WINAPI *t_RtlVerifyVersionInfo)(PVOID, ULONG, ULONG_PTR);
static t_RtlVerifyVersionInfo o_RtlVerifyVersionInfo;
static LONG WINAPI hk_RtlVerifyVersionInfo(PVOID vi, ULONG type, ULONG_PTR cond){ if(g_tls) return o_RtlVerifyVersionInfo(vi,type,cond); char cbuf[256]; CALLER(); LONG r=o_RtlVerifyVersionInfo(vi,type,cond); LOG("CALL RtlVerifyVersionInfo caller=%s type=%lx cond=%llx ret=%08lx",cbuf,type,(unsigned long long)cond,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQueryLicenseValue)(PUNICODE_STRING, PULONG, PVOID, ULONG, PULONG);
static t_NtQueryLicenseValue o_NtQueryLicenseValue;
static NTSTATUS WINAPI hk_NtQueryLicenseValue(PUNICODE_STRING n, PULONG type, PVOID b, ULONG l, PULONG rl){ if(g_tls) return o_NtQueryLicenseValue(n,type,b,l,rl); char cbuf[256], nb[256]; CALLER(); u2a(n,nb,256); NTSTATUS r=o_NtQueryLicenseValue(n,type,b,l,rl); LOG("CALL NtQueryLicenseValue caller=%s name=%s len=%lu ret=%08lx",cbuf,nb,l,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQuerySystemEnvironmentValueEx)(PUNICODE_STRING, PVOID, PVOID, PULONG, PULONG);
static t_NtQuerySystemEnvironmentValueEx o_NtQuerySystemEnvironmentValueEx;
static NTSTATUS WINAPI hk_NtQuerySystemEnvironmentValueEx(PUNICODE_STRING n, PVOID guid, PVOID b, PULONG l, PULONG attr){ if(g_tls) return o_NtQuerySystemEnvironmentValueEx(n,guid,b,l,attr); char cbuf[256], nb[256]; CALLER(); u2a(n,nb,256); NTSTATUS r=o_NtQuerySystemEnvironmentValueEx(n,guid,b,l,attr); LOG("CALL NtQuerySystemEnvironmentValueEx caller=%s name=%s ret=%08lx",cbuf,nb,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtOpenDirectoryObject)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES);
static t_NtOpenDirectoryObject o_NtOpenDirectoryObject;
static NTSTATUS WINAPI hk_NtOpenDirectoryObject(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa){ if(g_tls) return o_NtOpenDirectoryObject(h,acc,oa); char cbuf[256], nb[512]; CALLER(); oa2a(oa,nb,512); NTSTATUS r=o_NtOpenDirectoryObject(h,acc,oa); LOG("CALL NtOpenDirectoryObject caller=%s name=%s acc=%lx ret=%08lx",cbuf,nb,acc,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtOpenSymbolicLinkObject)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES);
static t_NtOpenSymbolicLinkObject o_NtOpenSymbolicLinkObject;
static NTSTATUS WINAPI hk_NtOpenSymbolicLinkObject(PHANDLE h, ACCESS_MASK acc, POBJECT_ATTRIBUTES oa){ if(g_tls) return o_NtOpenSymbolicLinkObject(h,acc,oa); char cbuf[256], nb[512]; CALLER(); oa2a(oa,nb,512); NTSTATUS r=o_NtOpenSymbolicLinkObject(h,acc,oa); LOG("CALL NtOpenSymbolicLinkObject caller=%s name=%s acc=%lx ret=%08lx",cbuf,nb,acc,(unsigned long)r); return r; }
typedef NTSTATUS (WINAPI *t_NtQuerySymbolicLinkObject)(HANDLE, PUNICODE_STRING, PULONG);
static t_NtQuerySymbolicLinkObject o_NtQuerySymbolicLinkObject;
static NTSTATUS WINAPI hk_NtQuerySymbolicLinkObject(HANDLE h, PUNICODE_STRING out, PULONG rl){ if(g_tls) return o_NtQuerySymbolicLinkObject(h,out,rl); char cbuf[256], nb[512]; CALLER(); NTSTATUS r=o_NtQuerySymbolicLinkObject(h,out,rl); u2a(out,nb,512); LOG("CALL NtQuerySymbolicLinkObject caller=%s target=%s ret=%08lx",cbuf,nb,(unsigned long)r); return r; }

static int add_hook(HMODULE mod, const char *name, void *detour, void **orig){
  if(!mod){ LOG("HOOK %s: module missing",name); return 0; }
  void *t=(void*)GetProcAddress(mod,name);
  if(!t){ LOG("HOOK %s: export missing",name); return 0; }
  MH_STATUS st=MH_CreateHook(t,detour,orig);
  if(st!=MH_OK) LOG("HOOK %s at %p -> %d",name,t,(int)st);
  return st==MH_OK?1:0;
}
int wmain(int argc, wchar_t **argv){
  InitializeCriticalSection(&g_cs);
  for(int i=1;i<argc;i++){ if(!wcscmp(argv[i],L"--spoof")) g_spoof=1; if(!wcscmp(argv[i],L"--s0")) g_s0=1; if(!wcscmp(argv[i],L"--trap")) g_trap_mode=1; }
  MH_STATUS ms=MH_Initialize(); LOG("MinHook init -> %d spoof=%d",(int)ms,g_spoof);
  HMODULE kb=GetModuleHandleW(L"kernelbase.dll"); if(!kb) kb=LoadLibraryW(L"kernelbase.dll");
  HMODULE nt=GetModuleHandleW(L"ntdll.dll"); HMODULE adv=LoadLibraryW(L"advapi32.dll");
  int n=0;
  n+=add_hook(kb,"IsWow64Process2",hk_IsWow64Process2,(void**)&o_IsWow64Process2);
  n+=add_hook(kb,"IsProcessorFeaturePresent",hk_IsProcessorFeaturePresent,(void**)&o_IsProcessorFeaturePresent);
  n+=add_hook(kb,"GetSystemInfo",hk_GetSystemInfo,(void**)&o_GetSystemInfo);
  n+=add_hook(kb,"GetNativeSystemInfo",hk_GetNativeSystemInfo,(void**)&o_GetNativeSystemInfo);
  n+=add_hook(kb,"LoadLibraryW",hk_LoadLibraryW,(void**)&o_LoadLibraryW);
  n+=add_hook(kb,"LoadLibraryExW",hk_LoadLibraryExW,(void**)&o_LoadLibraryExW);
  n+=add_hook(kb,"GetProcAddress",hk_GetProcAddress,(void**)&o_GetProcAddress);
  n+=add_hook(kb,"VirtualProtect",hk_VirtualProtect,(void**)&o_VirtualProtect);
  n+=add_hook(adv,"RegOpenKeyExA",hk_RegOpenKeyExA,(void**)&o_RegOpenKeyExA);
  n+=add_hook(adv,"RegQueryValueExA",hk_RegQueryValueExA,(void**)&o_RegQueryValueExA);
  n+=add_hook(adv,"RegQueryValueExW",hk_RegQueryValueExW,(void**)&o_RegQueryValueExW);
  n+=add_hook(nt,"RtlGetVersion",hk_RtlGetVersion,(void**)&o_RtlGetVersion);
  n+=add_hook(nt,"NtQueryInformationProcess",hk_NtQueryInformationProcess,(void**)&o_NtQueryInformationProcess);
  n+=add_hook(nt,"NtQuerySystemInformation",hk_NtQuerySystemInformation,(void**)&o_NtQuerySystemInformation);
  n+=add_hook(nt,"NtOpenFile",hk_NtOpenFile,(void**)&o_NtOpenFile);
  n+=add_hook(nt,"NtCreateFile",hk_NtCreateFile,(void**)&o_NtCreateFile);
  n+=add_hook(nt,"NtQueryAttributesFile",hk_NtQueryAttributesFile,(void**)&o_NtQueryAttributesFile);
  n+=add_hook(nt,"NtOpenKey",hk_NtOpenKey,(void**)&o_NtOpenKey);
  n+=add_hook(nt,"NtQueryValueKey",hk_NtQueryValueKey,(void**)&o_NtQueryValueKey);
  n+=add_hook(nt,"NtQueryVirtualMemory",hk_NtQueryVirtualMemory,(void**)&o_NtQueryVirtualMemory);
  n+=add_hook(nt,"NtProtectVirtualMemory",hk_NtProtectVirtualMemory,(void**)&o_NtProtectVirtualMemory);
  n+=add_hook(nt,"NtAllocateVirtualMemory",hk_NtAllocateVirtualMemory,(void**)&o_NtAllocateVirtualMemory);
  n+=add_hook(nt,"NtFreeVirtualMemory",hk_NtFreeVirtualMemory,(void**)&o_NtFreeVirtualMemory);
  n+=add_hook(nt,"NtMapViewOfSection",hk_NtMapViewOfSection,(void**)&o_NtMapViewOfSection);
  n+=add_hook(nt,"NtUnmapViewOfSection",hk_NtUnmapViewOfSection,(void**)&o_NtUnmapViewOfSection);
  n+=add_hook(nt,"NtCreateSection",hk_NtCreateSection,(void**)&o_NtCreateSection);
  n+=add_hook(nt,"NtOpenSection",hk_NtOpenSection,(void**)&o_NtOpenSection);
  n+=add_hook(nt,"NtDelayExecution",hk_NtDelayExecution,(void**)&o_NtDelayExecution);
  n+=add_hook(nt,"NtRaiseHardError",hk_NtRaiseHardError,(void**)&o_NtRaiseHardError);
  n+=add_hook(nt,"NtTerminateProcess",hk_NtTerminateProcess,(void**)&o_NtTerminateProcess);
  n+=add_hook(nt,"NtDeviceIoControlFile",hk_NtDeviceIoControlFile,(void**)&o_NtDeviceIoControlFile);
  n+=add_hook(nt,"NtQueryInformationThread",hk_NtQueryInformationThread,(void**)&o_NtQueryInformationThread);
  n+=add_hook(nt,"NtSetInformationThread",hk_NtSetInformationThread,(void**)&o_NtSetInformationThread);
  n+=add_hook(nt,"NtQueryObject",hk_NtQueryObject,(void**)&o_NtQueryObject);
  n+=add_hook(nt,"NtOpenProcess",hk_NtOpenProcess,(void**)&o_NtOpenProcess);
  n+=add_hook(nt,"NtQueryPerformanceCounter",hk_NtQueryPerformanceCounter,(void**)&o_NtQueryPerformanceCounter);
  n+=add_hook(nt,"NtQuerySystemTime",hk_NtQuerySystemTime,(void**)&o_NtQuerySystemTime);
  n+=add_hook(nt,"LdrLoadDll",hk_LdrLoadDll,(void**)&o_LdrLoadDll);
  n+=add_hook(nt,"LdrGetProcedureAddress",hk_LdrGetProcedureAddress,(void**)&o_LdrGetProcedureAddress);
  n+=add_hook(nt,"LdrGetDllHandle",hk_LdrGetDllHandle,(void**)&o_LdrGetDllHandle);
  n+=add_hook(nt,"RtlAddVectoredExceptionHandler",hk_RtlAddVectoredExceptionHandler,(void**)&o_RtlAddVectoredExceptionHandler);
  n+=add_hook(nt,"RtlRemoveVectoredExceptionHandler",hk_RtlRemoveVectoredExceptionHandler,(void**)&o_RtlRemoveVectoredExceptionHandler);
  n+=add_hook(nt,"RtlVerifyVersionInfo",hk_RtlVerifyVersionInfo,(void**)&o_RtlVerifyVersionInfo);
  n+=add_hook(nt,"NtQueryLicenseValue",hk_NtQueryLicenseValue,(void**)&o_NtQueryLicenseValue);
  n+=add_hook(nt,"NtQuerySystemEnvironmentValueEx",hk_NtQuerySystemEnvironmentValueEx,(void**)&o_NtQuerySystemEnvironmentValueEx);
  n+=add_hook(nt,"NtOpenDirectoryObject",hk_NtOpenDirectoryObject,(void**)&o_NtOpenDirectoryObject);
  n+=add_hook(nt,"NtOpenSymbolicLinkObject",hk_NtOpenSymbolicLinkObject,(void**)&o_NtOpenSymbolicLinkObject);
  n+=add_hook(nt,"NtQuerySymbolicLinkObject",hk_NtQuerySymbolicLinkObject,(void**)&o_NtQuerySymbolicLinkObject);
  refresh_cache();
  LOG("hooks created=%d cached_mods=%d",n,g_nmods);
  ms=MH_EnableHook(MH_ALL_HOOKS); LOG("hooks enabled -> %d",(int)ms);
  g_ready=1;
  AddVectoredExceptionHandler(1, trap_veh);
  const wchar_t *path = L"version.dll"; for(int i=1;i<argc;i++){ if(argv[i][0]!=L'-'){ path=argv[i]; break; } }
  SetLastError(0);
  HMODULE h=LoadLibraryW(path); DWORD e=GetLastError();
  LOG("LoadLibraryW -> %p err=%lu",h,e);
  if(h){ Sleep(300); FreeLibrary(h); }
  LOG("vtrace2 done calls=%d faults=%ld",g_count,g_nfault); for(LONG i=0;i<g_nfault && i<2048;i++) LOG("FAULT off=%lx",(unsigned long)g_faults[i]);
  return 0;
}
