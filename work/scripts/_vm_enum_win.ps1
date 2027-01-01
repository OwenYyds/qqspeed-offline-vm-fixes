$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class WEnum {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 public static List<string> All(){ var res=new List<string>(); EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(256); GetClassName(h,c,256); uint pid; GetWindowThreadProcessId(h,out pid); RECT r; GetWindowRect(h,out r); res.Add(h.ToInt64()+"|"+pid+"|"+c.ToString()+"|"+t.ToString()+"|"+r.L+","+r.T+","+r.R+","+r.B); return true; }, IntPtr.Zero); return res; }
}
"@
$lines = [WEnum]::All()
[IO.File]::WriteAllLines('C:\Windows\Temp\win_list.txt', $lines, (New-Object Text.UTF8Encoding $false))
$lines | ForEach-Object { $_ }
