Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
"screen=$($b.Width)x$($b.Height)"
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save('C:\Windows\Temp\desk_owen.png',[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WZ {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static string Dump(){
  string res=""; IntPtr fg=GetForegroundWindow();
  EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; var s=new StringBuilder(256); GetWindowText(h,s,256); var c=new StringBuilder(128); GetClassName(h,c,128); uint p; GetWindowThreadProcessId(h,out p); RECT r; GetWindowRect(h,out r);
   res+=(h==fg?"*FG* ":"")+"hwnd="+h.ToInt64()+" pid="+p+" class="+c+" title="+s+" rect="+r.L+","+r.T+","+r.R+","+r.B+"\n"; return true; },IntPtr.Zero); return res; }
}
"@
[WZ]::Dump()
