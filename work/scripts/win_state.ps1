Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WSt {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string All(){ var sb=new StringBuilder(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(128); GetClassName(h,c,128); if(IsWindowVisible(h) && t.Length>0){ RECT r; GetWindowRect(h,out r); sb.AppendLine("pid="+p+" h="+h+" class="+c+" title="+t+" rect="+r.L+","+r.T+","+r.R+","+r.B); } return true; }, IntPtr.Zero); return sb.ToString(); }
}
"@
[WSt]::All()
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) cpu=$([math]::Round($_.CPU,1)) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
