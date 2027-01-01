$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WW {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll",EntryPoint="GetWindowLongPtrW")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int i);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(uint want){
  var sb=new StringBuilder();
  EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p!=want) return true; var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256); RECT r; GetWindowRect(h,out r);
    long st=GetWindowLongPtr(h,-16).ToInt64();
    sb.AppendLine(string.Format("TOP h=0x{0:X} class=[{1}] title=[{2}] rect={3},{4},{5},{6} vis={7} en={8} icon={9} style=0x{10:X}",h.ToInt64(),c,t,r.L,r.T,r.R,r.B,IsWindowVisible(h),IsWindowEnabled(h),IsIconic(h),st));
    EnumChildWindows(h,(ch,ll)=>{ var cc=new StringBuilder(128); GetClassName(ch,cc,128); var ct=new StringBuilder(256); GetWindowText(ch,ct,256); RECT cr; GetWindowRect(ch,out cr); long cs=GetWindowLongPtr(ch,-16).ToInt64(); sb.AppendLine(string.Format("  CHILD h=0x{0:X} class=[{1}] title=[{2}] rect={3},{4},{5},{6} vis={7} en={8} style=0x{9:X}",ch.ToInt64(),cc,ct,cr.L,cr.T,cr.R,cr.B,IsWindowVisible(ch),IsWindowEnabled(ch),cs)); return true;},IntPtr.Zero);
    return true;},IntPtr.Zero);
  return sb.ToString();
 }
 public static string ShowAll(uint want){ var sb=new StringBuilder(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p!=want) return true; var c=new StringBuilder(128); GetClassName(h,c,128); if(c.ToString()=="GAMEAPP"||c.ToString()=="QQSpeed"||c.ToString()=="#32770"){ ShowWindow(h,5); sb.AppendLine(string.Format("show 0x{0:X} {1}",h.ToInt64(),c)); } return true;},IntPtr.Zero); return sb.ToString(); }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
"pid=$($g.Id) mainHwnd=$('0x{0:X}' -f $g.MainWindowHandle.ToInt64()) title=$($g.MainWindowTitle)"
[WW]::ShowAll([uint32]$g.Id)
Start-Sleep -Milliseconds 500
[WW]::Dump([uint32]$g.Id)
"--- all processes with windows ---"
Get-Process | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { "  $($_.ProcessName) pid=$($_.Id) hwnd=$('0x{0:X}' -f $_.MainWindowHandle.ToInt64()) title=$($_.MainWindowTitle)" }
"--- copy logs ---"
Copy-Item -LiteralPath 'C:\Windows\Temp\render.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\livewins_render.log' -Force -ErrorAction SilentlyContinue
Copy-Item -LiteralPath 'C:\Windows\Temp\archhook.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\livewins_archhook.log' -Force -ErrorAction SilentlyContinue
