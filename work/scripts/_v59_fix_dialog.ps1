$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class WEnum2 {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 public static List<string> All(){ var res=new List<string>(); EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(256); GetClassName(h,c,256); uint pid; GetWindowThreadProcessId(h,out pid); RECT r; GetWindowRect(h,out r); res.Add(h.ToInt64()+"|"+pid+"|"+c.ToString()+"|"+t.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B); return true; }, IntPtr.Zero); return res; }
 public static int CloseDialogs(){ int n=0; EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(256); GetClassName(h,c,256); if(c.ToString()=="#32770" && (t.ToString().Contains("System Error") || t.ToString().Contains("GameApp.exe"))){ PostMessage(h,0x0010,IntPtr.Zero,IntPtr.Zero); n++; } return true; }, IntPtr.Zero); return n; }
}
"@
'--- windows before ---'
[WEnum2]::All() | ForEach-Object { $_ }
$n=[WEnum2]::CloseDialogs()
"closed dialogs: $n"
Start-Sleep -Milliseconds 1200
'--- windows after ---'
[WEnum2]::All() | ForEach-Object { $_ }
