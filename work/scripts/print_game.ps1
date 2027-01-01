Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WPrint {
 public delegate bool EnumProc(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
 [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 public struct RECT{public int L,T,R,B;}
 public static IntPtr Find(uint pid){ IntPtr found=IntPtr.Zero; EnumWindows((h,l)=>{ var c=new StringBuilder(64); GetClassName(h,c,64); uint p; GetWindowThreadProcessId(h,out p); if(p==pid && c.ToString()=="GAMEAPP"){found=h; return false;} return true; },IntPtr.Zero); return found; }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(!$g){ "no GameApp"; exit }
$h=[WPrint]::Find([uint32]$g.Id); "hwnd=$($h.ToInt64())"
$r=New-Object WPrint+RECT; [WPrint]::GetWindowRect($h,[ref]$r) | Out-Null; $w=$r.R-$r.L; $hh=$r.B-$r.T; "rect=$($r.L),$($r.T),$($r.R),$($r.B) size=${w}x${hh}"
$bmp=New-Object System.Drawing.Bitmap $w,$hh
$gr=[System.Drawing.Graphics]::FromImage($bmp); $hdc=$gr.GetHdc()
$ok=[WPrint]::PrintWindow($h,$hdc,2); $gr.ReleaseHdc($hdc); $gr.Dispose()
"PrintWindow ok=$ok"
$bmp.Save('C:\Windows\Temp\game_print.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
