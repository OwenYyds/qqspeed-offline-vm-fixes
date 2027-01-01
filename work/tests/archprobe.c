#include <windows.h>
#include <stdio.h>
#include <intrin.h>
#include <winnt.h>

typedef BOOL (WINAPI *PFN_IsWow64Process2)(HANDLE, USHORT*, USHORT*);
typedef HRESULT (WINAPI *PFN_GetMachineTypeAttributes)(USHORT, int*);

static void print_si(const char* tag, const SYSTEM_INFO* si) {
    printf("%s: arch=%u level=%u rev=%u ncpu=%lu type=%lu page=%lu gran=%lu min=%p max=%p mask=%p\n",
        tag, si->wProcessorArchitecture, si->wProcessorLevel, si->wProcessorRevision,
        (unsigned long)si->dwNumberOfProcessors, (unsigned long)si->dwProcessorType,
        (unsigned long)si->dwPageSize, (unsigned long)si->dwAllocationGranularity,
        si->lpMinimumApplicationAddress, si->lpMaximumApplicationAddress, si->dwActiveProcessorMask);
}
int main(void) {
    SYSTEM_INFO si; GetSystemInfo(&si); print_si("GetSystemInfo", &si);
    GetNativeSystemInfo(&si); print_si("GetNativeSystemInfo", &si);
    BOOL wow = FALSE; IsWow64Process(GetCurrentProcess(), &wow);
    printf("IsWow64Process: wow=%d\n", wow);
    HMODULE k32 = GetModuleHandleW(L"kernel32.dll");
    PFN_IsWow64Process2 p2 = (PFN_IsWow64Process2)GetProcAddress(k32, "IsWow64Process2");
    if (p2) { USHORT pm=0xffff, nm=0xffff; BOOL r = p2(GetCurrentProcess(), &pm, &nm); printf("IsWow64Process2: ret=%d err=%lu processMachine=0x%04x nativeMachine=0x%04x\n", r, GetLastError(), pm, nm); }
    PFN_GetMachineTypeAttributes gma = (PFN_GetMachineTypeAttributes)GetProcAddress(k32, "GetMachineTypeAttributes");
    if (gma) { int attrs=0; HRESULT hr=gma(0x8664,&attrs); printf("GetMachineTypeAttributes(AMD64): hr=0x%08lx attrs=0x%x\n",(unsigned long)hr,attrs); attrs=0; hr=gma(0xaa64,&attrs); printf("GetMachineTypeAttributes(ARM64): hr=0x%08lx attrs=0x%x\n",(unsigned long)hr,attrs); }
    printf("IsProcessorFeaturePresent true values:");
    for (int i=0;i<=60;i++) { if (IsProcessorFeaturePresent(i)) printf(" %d", i); }
    printf("\n");
    int regs[4]={0};
    __cpuid(regs, 0);
    printf("CPUID leaf0: max=%08x vendor='%c%c%c%c%c%c%c%c%c%c%c%c'\n", regs[0],
        regs[1]&0xff,(regs[1]>>8)&0xff,(regs[1]>>16)&0xff,(regs[1]>>24)&0xff,
        regs[3]&0xff,(regs[3]>>8)&0xff,(regs[3]>>16)&0xff,(regs[3]>>24)&0xff,
        regs[2]&0xff,(regs[2]>>8)&0xff,(regs[2]>>16)&0xff,(regs[2]>>24)&0xff);
    __cpuid(regs, 1);
    printf("CPUID leaf1: eax=%08x ebx=%08x ecx=%08x edx=%08x\n", regs[0],regs[1],regs[2],regs[3]);
    __cpuid(regs, 0x40000000);
    printf("CPUID 0x40000000: eax=%08x ebx=%08x ecx=%08x edx=%08x\n", regs[0],regs[1],regs[2],regs[3]);
    HKEY hk; if (RegOpenKeyExW(HKEY_LOCAL_MACHINE, L"HARDWARE\\DESCRIPTION\\System\\CentralProcessor\\0", 0, KEY_READ, &hk)==ERROR_SUCCESS) {
        wchar_t buf[512]; DWORD sz=sizeof(buf); DWORD type=0;
        const wchar_t* names[]={L"ProcessorNameString",L"Identifier",L"VendorIdentifier",L"FeatureSet",L"~MHz"};
        for (int i=0;i<5;i++){ sz=sizeof(buf); if (RegQueryValueExW(hk,names[i],0,&type,(LPBYTE)buf,&sz)==ERROR_SUCCESS && type==REG_SZ) wprintf(L"REG %s = %s\n", names[i], buf); }
        RegCloseKey(hk);
    }
    wchar_t* envs[]={L"PROCESSOR_ARCHITECTURE",L"PROCESSOR_ARCHITEW6432",L"PROCESSOR_IDENTIFIER",L"NUMBER_OF_PROCESSORS",L"PROCESSOR_LEVEL",L"PROCESSOR_REVISION"};
    for (int i=0;i<6;i++){ wchar_t* v=_wgetenv(envs[i]); wprintf(L"ENV %s = %s\n", envs[i], v?v:L"(null)"); }
    HKEY hk2; if (RegOpenKeyExW(HKEY_LOCAL_MACHINE, L"SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment", 0, KEY_READ, &hk2)==ERROR_SUCCESS) {
        wchar_t buf[512]; DWORD sz=sizeof(buf); DWORD type=0;
        if (RegQueryValueExW(hk2,L"PROCESSOR_ARCHITECTURE",0,&type,(LPBYTE)buf,&sz)==ERROR_SUCCESS) wprintf(L"REG SystemEnv PROCESSOR_ARCHITECTURE = %s\n", buf);
        RegCloseKey(hk2);
    }
    return 0;
}
