#include <windows.h>
#include <stdio.h>
int main(int argc,char**argv){
    const char* name = argc>1?argv[1]:"ntdll.dll";
    const char* out = argc>2?argv[2]:"C:\\Windows\\Temp\\mod.bin";
    HMODULE h = GetModuleHandleA(name);
    if(!h) h = LoadLibraryA(name);
    printf("mod=%s base=%p\n",name,(void*)h);
    if(!h) return 1;
    unsigned char *b=(unsigned char*)h;
    DWORD pe=*(DWORD*)(b+0x3c);
    DWORD sz=*(DWORD*)(b+pe+0x50);
    printf("size=%lu\n",sz);
    FILE *f=fopen(out,"wb");
    if(!f){printf("fopen fail %s err=%lu\n",out,GetLastError()); return 2;}
    fwrite(b,1,sz,f); fclose(f);
    printf("wrote %s\n",out);
    return 0;
}
