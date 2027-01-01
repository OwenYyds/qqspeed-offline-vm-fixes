$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class Geom {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 public static string List(){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     if(!IsWindowVisible(h)) return true;
     var cls=new StringBuilder(64); GetClassName(h,cls,64);
     RECT r; GetWindowRect(h,out r);
     var t=new StringBuilder(128); GetWindowText(h,t,128);
     sb.AppendLine("hwnd="+h.ToInt64()+" cls=["+cls+"] rect="+r.L+","+r.T+","+r.R+","+r.B+" text=["+t+"]");
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
}
"@
$scr=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
"screen=$($scr.Width)x$($scr.Height) dpiAware_call=$([Geom]::SetProcessDPIAware())"
$cur=New-Object Geom+POINT; [Geom]::GetCursorPos([ref]$cur)|Out-Null; "cursor=$($cur.X),$($cur.Y) fg=$([Geom]::GetForegroundWindow().ToInt64())"
"--- after SetProcessDPIAware ---"
$scr2=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
"screen2=$($scr2.Width)x$($scr2.Height)"
[Geom]::List() | Where-Object { $_ -match 'GAMEAPP|ConsoleWindowClass|QQSpeed|ApplicationFrame' }
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size $b.Width,$b.Height))
$gr.Dispose()
$bmp.Save('C:\Windows\Temp\cap_full2.png',[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_full2.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_full2.png' -Force
'full copied'
