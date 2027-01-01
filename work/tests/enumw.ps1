Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class EW {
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
      if(IsWindowVisible(h)) {
        uint pid; GetWindowThreadProcessId(h,out pid);
        var cb=new StringBuilder(64); GetClassName(h,cb,64);
        var tb=new StringBuilder(256); GetWindowText(h,tb,256);
        RECT r; GetWindowRect(h,out r);
        if(r.R-r.L>50 && r.B-r.T>50) s += "h="+h.ToInt64()+" pid="+pid+" class=["+cb+"] title=["+tb+"] rect="+r.L+","+r.T+","+r.R+","+r.B+"\n";
      }
      return true; }, IntPtr.Zero);
    return s;
  }
}
"@
Set-Content -LiteralPath 'C:\Windows\Temp\enumw_out.txt' -Value ([EW]::List()) -Encoding UTF8
