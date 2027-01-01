Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WinEnum3 {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(){
   var sb=new StringBuilder(); IntPtr fg=GetForegroundWindow();
   EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(256); GetWindowText(h,t,256); RECT r; GetWindowRect(h,out r);
     sb.AppendLine((h==fg?"*FG* ":"")+"hwnd="+h.ToInt64()+" pid="+p+" class=["+c+"] title=["+t+"] rect="+r.L+","+r.T+","+r.R+","+r.B);
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
Write-Output ([WinEnum3]::Dump())
Write-Output "=== powershell procs ==="
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) created=$($_.CreationDate) cmd=$($_.CommandLine)" }
