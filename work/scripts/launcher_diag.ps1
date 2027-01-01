Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WDiag {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(uint pid){ var sb=new StringBuilder(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid){ var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(128); GetClassName(h,c,128); RECT r; GetWindowRect(h,out r); sb.AppendLine("TOP h="+h+" vis="+IsWindowVisible(h)+" class="+c+" title="+t+" rect="+r.L+","+r.T+","+r.R+","+r.B); if(IsWindowVisible(h)) EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(128); GetWindowText(ch,x,128); var y=new StringBuilder(64); GetClassName(ch,y,64); RECT rr; GetWindowRect(ch,out rr); sb.AppendLine("  CH h="+ch+" vis="+IsWindowVisible(ch)+" class="+y+" text="+x+" rect="+rr.L+","+rr.T+","+rr.R+","+rr.B); return true; }, IntPtr.Zero); } return true; }, IntPtr.Zero); return sb.ToString(); }
}
"@
[WDiag]::Dump(6412)
Get-Process -Id 6412 -ErrorAction SilentlyContinue | Select-Object Id,CPU,WorkingSet64,Responding,MainWindowTitle | Format-List | Out-String
