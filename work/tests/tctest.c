#include <windows.h>
#include <objbase.h>
#include <stdio.h>
#include <stdlib.h>
static const GUID CLSID_T = {0x6962a8a2,0xbf55,0x4246,{0xad,0x5d,0x9d,0x26,0xe0,0xc1,0xe1,0xce}};
static const GUID IID_T = {0xa09760c9,0x6974,0x4ebc,{0xb4,0x3f,0xe0,0x3b,0x9c,0xae,0x27,0xff}};
static void do_com(void) {
  void* p=NULL; HRESULT hr=CoCreateInstance(&CLSID_T,NULL,CLSCTX_ALL,&IID_T,&p);
  printf("CoCreateInstance hr=0x%08lx ppv=%p\n",(unsigned long)hr,p); fflush(stdout);
}
static void do_malloc(void){ for(int i=0;i<100;i++){void* p=malloc(1000+i*13); if(p) memset(p,0x41,1000+i*13);} printf("malloc loop done\n"); fflush(stdout); }
int wmain(int argc, wchar_t** argv){
  int mode = argc>2 ? _wtoi(argv[2]) : 0;
  printf("tctest mode=%d\n",mode); fflush(stdout);
  HRESULT ci=CoInitializeEx(NULL,COINIT_APARTMENTTHREADED); printf("CoInitializeEx=0x%08lx\n",(unsigned long)ci); fflush(stdout);
  if(mode==4){ do_com(); }
  if(mode!=4 && mode!=5){ HMODULE h=LoadLibraryW(argv[1]); printf("LoadLibrary=%p err=%lu\n",h,GetLastError()); fflush(stdout); }
  if(mode==2||mode==3||mode==6||mode==7){ do_malloc(); }
  if(mode==3||mode==6||mode==7||mode==4){ do_com(); }
  if(mode==5){ HMODULE h=LoadLibraryW(argv[1]); printf("LoadLibrary=%p err=%lu\n",h,GetLastError()); fflush(stdout); do_malloc(); }
  if(mode==8){ HANDLE hp=GetProcessHeap(); for(int i=0;i<100;i++){void* p=HeapAlloc(hp,0,100+i); if(p) memset(p,0x42,100+i);} printf("HeapAlloc loop done\n"); fflush(stdout); }
  printf("tctest done\n"); fflush(stdout);
  return 0;
}
