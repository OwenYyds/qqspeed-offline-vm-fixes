#include <windows.h>
#include <objbase.h>
#include <stdio.h>
static const GUID CLSID_T = {0x6962a8a2,0xbf55,0x4246,{0xad,0x5d,0x9d,0x26,0xe0,0xc1,0xe1,0xce}};
static const GUID IID_T = {0xa09760c9,0x6974,0x4ebc,{0xb4,0x3f,0xe0,0x3b,0x9c,0xae,0x27,0xff}};
int wmain(int argc, wchar_t** argv) {
  printf("comtest x64 start\n"); fflush(stdout);
  HRESULT ci = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
  printf("CoInitializeEx=0x%08lx\n", (unsigned long)ci); fflush(stdout);
  if (argc > 1) {
    HMODULE h = LoadLibraryW(argv[1]);
    printf("LoadLibrary(%ls)=%p err=%lu\n", argv[1], h, GetLastError()); fflush(stdout);
  }
  for (int i=0;i<100;i++) { void* p = malloc(1000+i*13); if(p) memset(p,0x41,1000+i*13); }
  printf("malloc loop done\n"); fflush(stdout);
  void* p = NULL;
  HRESULT hr = CoCreateInstance(&CLSID_T, NULL, CLSCTX_ALL, &IID_T, &p);
  printf("CoCreateInstance hr=0x%08lx ppv=%p\n", (unsigned long)hr, p); fflush(stdout);
  if (p) ((IUnknown*)p)->lpVtbl->Release((IUnknown*)p);
  printf("comtest done\n"); fflush(stdout);
  return 0;
}
