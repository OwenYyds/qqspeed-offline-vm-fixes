#include <windows.h>
#include <stdio.h>
#include <intrin.h>
static void cp(unsigned l,unsigned s,unsigned*r){int a[4];__cpuidex(a,l,s);for(int i=0;i<4;i++)r[i]=a[i];}
int main(void){
 unsigned r[4]; char brand[49]={0};
 cp(0x80000000,0,r); printf("ext max=%08x\n",r[0]);
 for(unsigned i=0;i<5;i++){ cp(0x80000002+i,0,r); memcpy(brand+16*i,r,16); }
 printf("brand='%s'\n",brand);
 for(unsigned l=2;l<=6;l++){ cp(0x80000000+l,0,r); printf("ext %08x: %08x %08x %08x %08x\n",0x80000000+l,r[0],r[1],r[2],r[3]); }
 cp(0x40000000,0,r); printf("hv leaf: %08x %08x %08x %08x\n",r[0],r[1],r[2],r[3]);
 cp(7,0,r); printf("leaf7: %08x %08x %08x %08x\n",r[0],r[1],r[2],r[3]);
 unsigned char *k=(unsigned char*)0x7ffe0000;
 printf("KUSER: NtBuild=%u NtMajor=%u NtMinor=%u NativeArch=%u ProductType=%u SuiteMask=%u KdDebuggerEnabled=%u\n",
   *(unsigned*)(k+0x260),*(unsigned*)(k+0x26c),*(unsigned*)(k+0x270),*(unsigned short*)(k+0x2ea),
   *(unsigned char*)(k+0x264),*(unsigned short*)(k+0x2d0),*(unsigned char*)(k+0x2d4));
 printf("KUSER ProcessorFeatures:");
 for(int i=0;i<64;i++) if(k[0x274+i/8]&(1<<(i%8))) printf(" %d",i);
 printf("\n");
 fflush(stdout); return 0;
}
