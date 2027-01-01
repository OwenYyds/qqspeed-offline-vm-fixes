Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class FGInfo {
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern IntPtr GetActiveWindow();
 [DllImport("user32.dll")] public static extern IntPtr GetFocus();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowPlacement(IntPtr h, ref WINDOWPLACEMENT p);
 [DllImport("user32.dll")] public static extern IntPtr GetDesktopWindow();
 [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [StructLayout(LayoutKind.Sequential)] public struct WINDOWPLACEMENT{public int length,flags,showCmd; public POINT min,max; public RECT normal;}
 public static string Describe(IntPtr h){ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(128); GetClassName(h,c,128); var t=new StringBuilder(128); GetWindowText(h,t,128); var wp=new WINDOWPLACEMENT(); wp.length=Marshal.SizeOf(wp); GetWindowPlacement(h,ref wp); return "h="+h.ToInt64().ToString("X")+" pid="+p+" vis="+IsWindowVisible(h)+" icon="+IsIconic(h)+" show="+wp.showCmd+" class="+c+" title="+t; }
 public static string Run(){ var fg=GetForegroundWindow(); return "foreground: "+Describe(fg)+"\nactive: "+Describe(GetActiveWindow())+"\nshell: "+Describe(GetShellWindow())+"\ndesktop: "+Describe(GetDesktopWindow()); }
}
"@
[FGInfo]::Run()
