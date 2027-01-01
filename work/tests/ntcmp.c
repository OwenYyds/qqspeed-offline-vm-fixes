#include <windows.h>
#include <stdio.h>
#include <wchar.h>
#include <winternl.h>
typedef NTSTATUS (WINAPI *t_NtOpenSection)(PHANDLE, ACCESS_MASK, POBJECT_ATTRIBUTES);
typedef NTSTATUS (WINAPI *t_NtMapViewOfSection)(HANDLE, HANDLE, PVOID*, ULONG_PTR, SIZE_T, PLARGE_INTEGER, PSIZE_T, ULONG, ULONG, ULONG);
typedef NTSTATUS (WINAPI *t_NtUnmapViewOfSection)(HANDLE, PVOID);
typedef NTSTATUS (WINAPI *t_NtClose)(HANDLE);
static void hexdump(const unsigned char *p, int n){ for(int i=0;i<n;i++) printf("%02x ",p[i]); printf("\n"); }
int wmain(int argc, wchar_t **argv){
  HMODULE nt=GetModuleHandleW(L"ntdll.dll");
  printf("loaded ntdll=%p\n",nt);
  unsigned char *lb=(unsigned char*)nt;
  DWORD lfanew=*(DWORD*)(lb+0x3c); unsigned char *lnt=lb+lfanew;
  printf("loaded machine=%04x nsec=%u sizeimg=%lx\n",*(WORD*)(lnt+4),*(WORD*)(lnt+6),*(DWORD*)(lnt+24+56));
  t_NtOpenSection pOpen=(t_NtOpenSection)GetProcAddress(nt,"NtOpenSection");
  t_NtMapViewOfSection pMap=(t_NtMapViewOfSection)GetProcAddress(nt,"NtMapViewOfSection");
  t_NtUnmapViewOfSection pUnmap=(t_NtUnmapViewOfSection)GetProcAddress(nt,"NtUnmapViewOfSection");
  t_NtClose pClose=(t_NtClose)GetProcAddress(nt,"NtClose");
  printf("NtOpenSection=%p bytes: ",pOpen); hexdump((unsigned char*)pOpen,24);
  const wchar_t *target = argc>1 ? argv[1] : L"\\KnownDlls\\ntdll.dll";
  UNICODE_STRING us; us.Buffer=(PWSTR)target; us.Length=wcslen(target)*2; us.MaximumLength=us.Length+2;
  OBJECT_ATTRIBUTES oa; memset(&oa,0,sizeof(oa)); oa.Length=sizeof(oa); oa.ObjectName=&us;
  HANDLE sec=0; NTSTATUS st=pOpen(&sec,5,&oa); printf("open '%ls' -> %08lx h=%p\n",target,(unsigned long)st,sec);
  if(st) return 1;
  void *base=0; SIZE_T vs=0; st=pMap(sec,GetCurrentProcess(),&base,0,0,NULL,&vs,1,0,2);
  printf("map -> %08lx base=%p vs=%lx\n",(unsigned long)st,base,(unsigned long)vs);
  if(st<0) return 1;
  unsigned char *mb=(unsigned char*)base;
  printf("mapped MZ=%02x%02x e_lfanew=%lx machine=%04x nsec=%u sizeimg=%lx\n",mb[0],mb[1],*(DWORD*)(mb+0x3c),*(WORD*)(mb+*(DWORD*)(mb+0x3c)+4),*(WORD*)(mb+*(DWORD*)(mb+0x3c)+6),*(DWORD*)(mb+*(DWORD*)(mb+0x3c)+24+56));
  // find NtOpenSection RVA in mapped
  DWORD mf=*(DWORD*)(mb+0x3c); DWORD exp_rva=*(DWORD*)(mb+mf+24+112);
  IMAGE_EXPORT_DIRECTORY *ed=(IMAGE_EXPORT_DIRECTORY*)(mb+exp_rva);
  DWORD *funcs=(DWORD*)(mb+ed->AddressOfFunctions); DWORD *names=(DWORD*)(mb+ed->AddressOfNames); WORD *ords=(WORD*)(mb+ed->AddressOfNameOrdinals);
  const char *want[]={"NtOpenSection","NtMapViewOfSection","NtProtectVirtualMemory","NtRaiseHardError","NtQueryInformationProcess","NtAllocateVirtualMemory",NULL};
  for(int w=0;want[w];w++) for(DWORD i=0;i<ed->NumberOfNames;i++){ if(strcmp((char*)(mb+names[i]),want[w])==0){ DWORD rva=funcs[ords[i]]; printf("%s mapped rva=%lx bytes: ",want[w],rva); hexdump(mb+rva,24); if(rva<*(DWORD*)(mb+mf+24+56)){ printf("%s loaded+%lx bytes: ",want[w],rva); hexdump(lb+rva,24);} break; } }
  DWORD sizeimg=*(DWORD*)(mb+mf+24+56);
  DWORD diff=0, first=0; int printed=0; DWORD pages=0, diffpages=0;
  for(DWORD off=0; off<sizeimg; off+=0x1000){
    MEMORY_BASIC_INFORMATION mbi; if(VirtualQuery(lb+off,&mbi,sizeof(mbi)) && (mbi.Protect & (PAGE_READONLY|PAGE_READWRITE|PAGE_WRITECOPY|PAGE_EXECUTE_READ|PAGE_EXECUTE_READWRITE|PAGE_EXECUTE_WRITECOPY))){ pages++;
      int pd=0; DWORD lim=0x1000; if(off+lim>sizeimg) lim=sizeimg-off;
      for(DWORD j=0;j<lim;j++){ DWORD o=off+j; if(lb[o]!=mb[o]){ diff++; pd=1; if(!first) first=o; if(printed<40){ printf("DIFF off=%lx loaded=%02x mapped=%02x\n",o,lb[o],mb[o]); printed++; } } }
      if(pd) diffpages++;
    }
  }
  printf("compared readable pages=%lu diffpages=%lu diffs=%lu first=%lx sizeimg=%lx\n",(unsigned long)pages,(unsigned long)diffpages,(unsigned long)diff,(unsigned long)first,(unsigned long)sizeimg);
  if(argc>2){ HANDLE f=CreateFileW(argv[2],GENERIC_WRITE,0,NULL,CREATE_ALWAYS,FILE_ATTRIBUTE_NORMAL,NULL); if(f!=INVALID_HANDLE_VALUE){ DWORD wr=0; WriteFile(f,base,sizeimg,&wr,NULL); CloseHandle(f); printf("saved %lu bytes to %ls\n",wr,argv[2]); } }
  pUnmap(GetCurrentProcess(),base); pClose(sec);
  return 0;
}
