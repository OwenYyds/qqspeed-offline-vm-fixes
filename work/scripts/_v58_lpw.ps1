$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LPW {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h,IntPtr hdc,uint flags);
 [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h,out RECT r);
}
"@
$l = Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(-not $l){ 'launcher gone'; exit }
$h=$l.MainWindowHandle
$r=New-Object LPW+RECT; [LPW]::GetWindowRect($h,[ref]$r) | Out-Null
$c=New-Object LPW+RECT; [LPW]::GetClientRect($h,[ref]$c) | Out-Null
"pid=$($l.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) client=$($c.R)x$($c.B) visible=$([LPW]::IsWindowVisible($h)) title=[$($l.MainWindowTitle)]"
$w=$r.R-$r.L; $hh=$r.B-$r.T
$bmp=New-Object System.Drawing.Bitmap $w,$hh
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$hdc=$gr.GetHdc()
$ok=[LPW]::PrintWindow($h,$hdc,2)
$gr.ReleaseHdc($hdc); $gr.Dispose()
"pw=$ok"
$bmp.Save('C:\Windows\Temp\cap_v58_launcher2.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_v58_launcher2.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_v58_launcher2.png' -Force
'copied'
