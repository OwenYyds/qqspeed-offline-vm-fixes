Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class EW2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  public static string List() {
    string s="";
    EnumWindows((h,l)=>{
      uint pid; GetWindowThreadProcessId(h,out pid);
      var cb=new StringBuilder(64); GetClassName(h,cb,64);
      var tb=new StringBuilder(256); GetWindowText(h,tb,256);
      RECT r; GetWindowRect(h,out r);
      int w=r.R-r.L, hh=r.B-r.T;
      if(w>=700 && hh>=550) s += "h="+h.ToInt64()+" pid="+pid+" vis="+IsWindowVisible(h)+" class=["+cb+"] title=["+tb+"] rect="+r.L+","+r.T+","+r.R+","+r.B+" size="+w+"x"+hh+"\n";
      return true; }, IntPtr.Zero);
    return s;
  }
}
"@
Set-Content -LiteralPath 'C:\Windows\Temp\enumw2_out.txt' -Value ([EW2]::List()) -Encoding UTF8
