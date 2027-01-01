#include <windows.h>
#include <psapi.h>
#include <stdio.h>
#include <wchar.h>
#include <intrin.h>
#include <winternl.h>

typedef NTSTATUS (WINAPI *PFN_NtRaiseHardError)(ULONG, ULONG, ULONG, PULONG_PTR, ULONG, PULONG);
static void annot(DWORD_PTR a, wchar_t *out, int n){
  HMODULE mods[512]; DWORD need=0; wchar_t path[MAX_PATH];
  if(EnumProcessModules(GetCurrentProcess(),mods,sizeof(mods),&need)){
    int cnt=need/sizeof(HMODULE);
    for(int i=0;i<cnt;i++){
      MODULEINFO mi; if(GetModuleInformation(GetCurrentProcess(),mods[i],&mi,sizeof(mi))){
        DWORD_PTR b=(DWORD_PTR)mi.lpBaseOfDll, e=b+mi.SizeOfImage;
        if(a>=b && a<e){ GetModuleFileNameW(mods[i],path,MAX_PATH); const wchar_t *nm=wcsrchr(path,L'\\'); nm=nm?nm+1:path; _snwprintf(out,n,L"%ls+0x%llx",nm,(unsigned long long)(a-b)); return; }
      }
    }
  }
  _snwprintf(out,n,L"0x%llx",(unsigned long long)a);
}
static NTSTATUS WINAPI my_NtRaiseHardError(ULONG ErrorStatus, ULONG NumberOfParameters, ULONG UnicodeStringParameterMask, PULONG_PTR Parameters, ULONG ValidResponseOptions, PULONG Response){
  void *ret=__builtin_return_address(0); wchar_t b[256];
  annot((DWORD_PTR)ret,b,256);
  printf("HOOK NtRaiseHardError ret=%p (%ls) status=0x%lx nparams=%lu mask=0x%lx opt=%lu\n",ret,b,ErrorStatus,NumberOfParameters,UnicodeStringParameterMask,ValidResponseOptions); fflush(stdout);
  for(ULONG i=0;i<NumberOfParameters && i<8;i++){
    DWORD_PTR v = Parameters?Parameters[i]:0; annot(v,b,256);
    printf("  param[%lu]=0x%llx (%ls)",i,(unsigned long long)v,b);
    if(UnicodeStringParameterMask & (1u<<i)){ UNICODE_STRING *us=(UNICODE_STRING*)v; if(us && us->Buffer){ wchar_t tmp[256]={0}; SIZE_T rd=0; if(ReadProcessMemory(GetCurrentProcess(),us->Buffer,tmp,us->Length<510?us->Length:510,&rd)){ tmp[rd/2]=0; printf(" USTR len=%u '%ls'",us->Length,tmp); } } }
    printf("\n");
  }
  // dump stack qwords with annotations
  DWORD_PTR *sp=(DWORD_PTR*)__builtin_frame_address(0); sp=sp+2;
  for(int i=0;i<24;i++){ DWORD_PTR v=sp[i]; if(v>0x10000){ annot(v,b,256); printf("  stk+0x%02x=0x%llx (%ls)\n",i*8,(unsigned long long)v,b); } }
  // dump bytes around caller
  BYTE *p=(BYTE*)ret; printf("  code@ret-32: "); for(int i=-32;i<32;i++) printf("%02x",p[i]); printf("\n");
  if(Response) *Response=0;
  return 0;
}
int wmain(int argc, wchar_t **argv){
  HMODULE nt=GetModuleHandleW(L"ntdll.dll");
  PFN_NtRaiseHardError real=(PFN_NtRaiseHardError)GetProcAddress(nt,"NtRaiseHardError");
  printf("NtRaiseHardError real=%p bytes:",real); for(int i=0;i<16;i++) printf("%02x",((BYTE*)real)[i]); printf("\n"); fflush(stdout);
  DWORD old=0; VirtualProtect(real,16,PAGE_EXECUTE_READWRITE,&old);
  BYTE patch[12]={0x48,0xB8,0,0,0,0,0,0,0,0,0xFF,0xE0};
  *(void**)(patch+2)=(void*)my_NtRaiseHardError;
  memcpy(real,patch,12);
  FlushInstructionCache(GetCurrentProcess(),real,16);
  printf("hook installed\n"); fflush(stdout);
  const wchar_t *path = (argc > 1) ? argv[1] : L"version.dll";
  SetLastError(0);
  HMODULE h = LoadLibraryW(path);
  DWORD e = GetLastError();
  printf("LoadLibraryW -> %p err=%lu\n", (void*)h, e); fflush(stdout);
  if(h){ DWORD dummy=0; DWORD sz=GetFileVersionInfoSizeA("GameApp.exe",&dummy); printf("GetFileVersionInfoSizeA -> %lu err=%lu\n",sz,GetLastError()); fflush(stdout); Sleep(500); FreeLibrary(h); }
  printf("vertest2 done\n"); fflush(stdout);
  return 0;
}
