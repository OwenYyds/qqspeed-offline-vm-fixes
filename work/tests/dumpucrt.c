#include <windows.h>
#include <stdio.h>
int main(void){
    HMODULE h = GetModuleHandleA("ucrtbase.dll");
    if(!h) h = LoadLibraryA("ucrtbase.dll");
    printf("base=%p\n", (void*)h);
    if(!h) return 1;
    unsigned char *b=(unsigned char*)h;
    DWORD pe=*(DWORD*)(b+0x3c);
    DWORD sz=*(DWORD*)(b+pe+0x50);
    printf("size=%lu target=%p\n", sz, (void*)(b+0x161b7c));
    FILE *f=fopen("C:\\Windows\\Temp\\ucrtbase_x64.bin","wb");
    if(!f){perror("fopen"); return 2;}
    fwrite(b,1,sz,f); fclose(f);
    FILE *o=fopen("C:\\Windows\\Temp\\ucrtbase_x64_ctx.bin","wb");
    if(o){ fwrite(b+0x161b7c-0x40,1,0x100,o); fclose(o); }
    return 0;
}
