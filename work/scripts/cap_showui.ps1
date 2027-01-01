Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WCap {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern IntPtr GetWindowDC(IntPtr h);
 [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
 public struct RECT{public int L,T,R,B;}
 public static IntPtr Find(uint pid){ IntPtr f=IntPtr.Zero; EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(64); GetClassName(h,c,64); if(p==pid&&c.ToString()=="GAMEAPP"){f=h;return false;} return true;},IntPtr.Zero); return f; }
}
"@
$g=Get-Process -Name GameApp | Select-Object -First 1
$h=[WCap]::Find([uint32]$g.Id)
$r=New-Object WCap+RECT; [WCap]::GetWindowRect($h,[ref]$r)|Out-Null; $w=$r.R-$r.L; $hh=$r.B-$r.T
"hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B)"
# PrintWindow full content flag 2
$bmp=New-Object System.Drawing.Bitmap $w,$hh; $gr=[System.Drawing.Graphics]::FromImage($bmp); $hdc=$gr.GetHdc(); $ok=[WCap]::PrintWindow($h,$hdc,2); $gr.ReleaseHdc($hdc); $gr.Dispose(); $bmp.Save('C:\Windows\Temp\cap_pw.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "pw ok=$ok"
# PrintWindow flag 0
$bmp=New-Object System.Drawing.Bitmap $w,$hh; $gr=[System.Drawing.Graphics]::FromImage($bmp); $hdc=$gr.GetHdc(); $ok=[WCap]::PrintWindow($h,$hdc,0); $gr.ReleaseHdc($hdc); $gr.Dispose(); $bmp.Save('C:\Windows\Temp\cap_pw0.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "pw0 ok=$ok"
# CopyFromScreen desktop
$bmp=New-Object System.Drawing.Bitmap 1280,600; $gr=[System.Drawing.Graphics]::FromImage($bmp); $gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 1280,600)); $gr.Dispose(); $bmp.Save('C:\Windows\Temp\cap_scr.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "scr ok"

Copy-Item 'C:\Windows\Temp\cap_pw.png' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\showui_cap_pw.png' -Force
Copy-Item 'C:\Windows\Temp\cap_pw0.png' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\showui_cap_pw0.png' -Force
Copy-Item 'C:\Windows\Temp\cap_scr.png' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\showui_cap_scr.png' -Force
'copied'
