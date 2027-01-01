#include <windows.h>
#include <stdio.h>
#include <wchar.h>
static void show(const char*tag){ unsigned char *k=(unsigned char*)0x7ffe0000; printf("%s: NativeArch=%u NtBuild=%u\n",tag,*(unsigned short*)(k+0x2ea),*(unsigned*)(k+0x260)); fflush(stdout); }
int wmain(int argc, wchar_t **argv){
  show("before");
  DWORD old=0;
  BOOL ok=VirtualProtect((void*)0x7ffe0000,0x1000,PAGE_READWRITE,&old);
  printf("VirtualProtect ok=%d err=%lu oldprot=%lx\n",ok,GetLastError(),old); fflush(stdout);
  if(ok){
    unsigned short *p=(unsigned short*)0x7ffe02ea;
    unsigned short v=*p;
    *p=9; show("wrote9");
    *p=v; show("restored");
    DWORD tmp=0; VirtualProtect((void*)0x7ffe0000,0x1000,old,&tmp);
  }
  return 0;
}
