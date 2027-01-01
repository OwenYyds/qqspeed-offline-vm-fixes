#include <windows.h>
#include <tlhelp32.h>
#include <stdio.h>
#include <wchar.h>

typedef struct { DWORD_PTR base; DWORD size; wchar_t name[128]; } ModInfo;
static ModInfo g_mods[256]; static int g_nmods=0;
static CRITICAL_SECTION g_cs;
static DWORD g_pid=0;

static void refresh_mods(DWORD pid){
  HANDLE snap=CreateToolhelp32Snapshot(TH32CS_SNAPMODULE|TH32CS_SNAPMODULE32, pid);
  int n=0;
  if(snap!=INVALID_HANDLE_VALUE){
    MODULEENTRY32W me; me.dwSize=sizeof(me);
    if(Module32FirstW(snap,&me)){ do { if(n<256){ g_mods[n].base=(DWORD_PTR)me.modBaseAddr; g_mods[n].size=me.modBaseSize; wcsncpy(g_mods[n].name,me.szModule,127); g_mods[n].name[127]=0; n++; } } while(Module32NextW(snap,&me)); }
    CloseHandle(snap);
  }
  EnterCriticalSection(&g_cs); g_nmods=n; LeaveCriticalSection(&g_cs);
}
static const wchar_t* annot(DWORD_PTR a, wchar_t *buf, int n){
  EnterCriticalSection(&g_cs);
  for(int i=0;i<g_nmods;i++){ if(a>=g_mods[i].base && a<g_mods[i].base+g_mods[i].size){ _snwprintf(buf,n,L"%ls+0x%llx",g_mods[i].name,(unsigned long long)(a-g_mods[i].base)); LeaveCriticalSection(&g_cs); return buf; } }
  LeaveCriticalSection(&g_cs);
  _snwprintf(buf,n,L"0x%llx",(unsigned long long)a); return buf;
}
static HWND g_dlg=NULL;
static BOOL CALLBACK child_cb(HWND h, LPARAM l){ wchar_t cls[64], txt[64]; GetClassNameW(h,cls,64); GetWindowTextW(h,txt,64); if(!wcscmp(cls,L"Button") && (!wcscmp(txt,L"OK")||!wcscmp(txt,L"确定"))){ PostMessageW(h,BM_CLICK,0,0); return FALSE; } return TRUE; }
static BOOL CALLBACK top_cb(HWND h, LPARAM l){ if(!IsWindowVisible(h)) return TRUE; wchar_t cls[64], txt[256]; GetClassNameW(h,cls,64); GetWindowTextW(h,txt,256); if(!wcscmp(cls,L"#32770") && (wcsstr(txt,L"version.dll")||wcsstr(txt,L"VERSION.dll"))){ PostMessageW(h,WM_COMMAND,MAKEWPARAM(IDOK,BN_CLICKED),(LPARAM)h); EnumChildWindows(h,child_cb,0); g_dlg=h; return FALSE; } return TRUE; }
static DWORD WINAPI clicker(LPVOID p){ for(int i=0;i<200;i++){ Sleep(150); if(i>=12){ EnumWindows(top_cb,0); } } return 0; }

int wmain(int argc, wchar_t **argv){
  if(argc<2){ wprintf(L"usage: vdebug <exe> [args...]\n"); return 2; }
  InitializeCriticalSection(&g_cs);
  wchar_t cmd[2048]=L""; for(int i=1;i<argc;i++){ if(i>1) wcscat(cmd,L" "); wcscat(cmd,L"\""); wcscat(cmd,argv[i]); wcscat(cmd,L"\""); }
  STARTUPINFOW si; PROCESS_INFORMATION pi; ZeroMemory(&si,sizeof(si)); si.cb=sizeof(si);
  if(!CreateProcessW(NULL,cmd,NULL,NULL,FALSE,DEBUG_ONLY_THIS_PROCESS|CREATE_NEW_CONSOLE,NULL,NULL,&si,&pi)){ wprintf(L"CreateProcess failed %lu\n",GetLastError()); return 1; }
  g_pid=pi.dwProcessId; refresh_mods(g_pid);
  HANDLE th=CreateThread(NULL,0,clicker,NULL,0,NULL);
  wprintf(L"vdebug pid=%lu cmd=%ls\n",pi.dwProcessId,cmd); fflush(stdout);
  DEBUG_EVENT de; int exn=0;
  for(;;){
    if(!WaitForDebugEvent(&de,INFINITE)) break;
    DWORD st=DBG_CONTINUE;
    if(de.dwDebugEventCode==CREATE_PROCESS_DEBUG_EVENT){ if(de.u.CreateProcessInfo.hFile) CloseHandle(de.u.CreateProcessInfo.hFile); }
    else if(de.dwDebugEventCode==LOAD_DLL_DEBUG_EVENT){
      wchar_t path[512]=L"?"; if(de.u.LoadDll.hFile){ GetFinalPathNameByHandleW(de.u.LoadDll.hFile,path,512,FILE_NAME_NORMALIZED|VOLUME_NAME_DOS); }
      wprintf(L"[loaddll] base=%p %ls\n",de.u.LoadDll.lpBaseOfDll,path); fflush(stdout);
      if(de.u.LoadDll.hFile) CloseHandle(de.u.LoadDll.hFile);
      refresh_mods(g_pid);
    }
    else if(de.dwDebugEventCode==UNLOAD_DLL_DEBUG_EVENT){ wprintf(L"[unloaddll] base=%p\n",de.u.UnloadDll.lpBaseOfDll); fflush(stdout); }
    else if(de.dwDebugEventCode==OUTPUT_DEBUG_STRING_EVENT){
      DEBUG_EVENT *d=&de; (void)d;
    }
    else if(de.dwDebugEventCode==EXCEPTION_DEBUG_EVENT){
      EXCEPTION_DEBUG_INFO *ei=&de.u.Exception; exn++;
      HANDLE hThread=OpenThread(THREAD_GET_CONTEXT|THREAD_QUERY_INFORMATION,FALSE,de.dwThreadId);
      CONTEXT ctx; ZeroMemory(&ctx,sizeof(ctx)); ctx.ContextFlags=CONTEXT_FULL;
      BOOL got=GetThreadContext(hThread,&ctx);
      wchar_t b1[256],b2[256]; DWORD_PTR ea=(DWORD_PTR)ei->ExceptionRecord.ExceptionAddress;
      wprintf(L"[EXC #%d] tid=%lu code=0x%08lx flags=0x%lx addr=0x%llx (%ls) first=%d\n",exn,de.dwThreadId,ei->ExceptionRecord.ExceptionCode,ei->ExceptionRecord.ExceptionFlags,(unsigned long long)ea,annot(ea,b1,256),ei->dwFirstChance); fflush(stdout);
      for(DWORD p=0;p<ei->ExceptionRecord.NumberParameters && p<8;p++) wprintf(L"    param[%lu]=0x%llx\n",p,(unsigned long long)ei->ExceptionRecord.ExceptionInformation[p]);
      if(got){
        wprintf(L"    rip=0x%llx (%ls) rsp=0x%llx rbp=0x%llx\n",(unsigned long long)ctx.Rip,annot(ctx.Rip,b1,256),(unsigned long long)ctx.Rsp,(unsigned long long)ctx.Rbp);
        wprintf(L"    rax=%llx rbx=%llx rcx=%llx rdx=%llx rsi=%llx rdi=%llx r8=%llx r9=%llx r10=%llx r11=%llx r12=%llx r13=%llx r14=%llx r15=%llx\n",(unsigned long long)ctx.Rax,(unsigned long long)ctx.Rbx,(unsigned long long)ctx.Rcx,(unsigned long long)ctx.Rdx,(unsigned long long)ctx.Rsi,(unsigned long long)ctx.Rdi,(unsigned long long)ctx.R8,(unsigned long long)ctx.R9,(unsigned long long)ctx.R10,(unsigned long long)ctx.R11,(unsigned long long)ctx.R12,(unsigned long long)ctx.R13,(unsigned long long)ctx.R14,(unsigned long long)ctx.R15);
        DWORD_PTR *sp=(DWORD_PTR*)ctx.Rsp; for(int i=0;i<24;i++){ DWORD_PTR v=0; SIZE_T rd=0; if(!ReadProcessMemory(pi.hProcess,(void*)(ctx.Rsp+i*8),&v,8,&rd)||rd!=8) break; if(v>0x10000){ wprintf(L"    [rsp+0x%02x]=0x%llx (%ls)\n",i*8,(unsigned long long)v,annot(v,b2,256)); } }
      }
      CloseHandle(hThread);
      if(ei->ExceptionRecord.ExceptionCode==EXCEPTION_BREAKPOINT && exn==1) st=DBG_CONTINUE; else st=DBG_EXCEPTION_NOT_HANDLED;
      fflush(stdout);
    }
    else if(de.dwDebugEventCode==EXIT_PROCESS_DEBUG_EVENT){ wprintf(L"[EXIT] code=0x%lx\n",de.u.ExitProcess.dwExitCode); fflush(stdout); ContinueDebugEvent(de.dwProcessId,de.dwThreadId,DBG_CONTINUE); break; }
    if(!ContinueDebugEvent(de.dwProcessId,de.dwThreadId,st)){ wprintf(L"ContinueDebugEvent failed %lu\n",GetLastError()); break; }
  }
  WaitForSingleObject(th,5000); CloseHandle(pi.hThread); CloseHandle(pi.hProcess); return 0;
}
