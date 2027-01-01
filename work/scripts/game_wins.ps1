Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class GW {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll",EntryPoint="GetWindowLongPtrW")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
 [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int attr, out int val, int sz);
 public struct RECT{public int L,T,R,B;}
 static string Line(IntPtr h,string pre){ var t=new StringBuilder(256); GetWindowText(h,t,256); var c=new StringBuilder(128); GetClassName(h,c,128); RECT r; GetWindowRect(h,out r); int cloak=-1; DwmGetWindowAttribute(h,14,out cloak,4); return pre+"h="+h+" vis="+IsWindowVisible(h)+" cloak="+cloak+" class="+c+" title="+t+" rect="+r.L+","+r.T+","+r.R+","+r.B+" style=0x"+((long)GetWindowLongPtr(h,-16)).ToString("X")+" ex=0x"+((long)GetWindowLongPtr(h,-20)).ToString("X"); }
 public static string All(uint pid){ var sb=new StringBuilder(); EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid){ sb.AppendLine(Line(h,"TOP ")); EnumChildWindows(h,(ch,cl)=>{ sb.AppendLine(Line(ch,"  CH ")); return true; }, IntPtr.Zero); } return true; }, IntPtr.Zero); return sb.ToString(); }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ [GW]::All([uint32]$g.Id) }
