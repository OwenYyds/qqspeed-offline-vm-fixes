$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LCap {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
}
"@
$l = Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(-not $l){ 'launcher gone' } else {
  $h=$l.MainWindowHandle
  [LCap]::ShowWindow($h,9) | Out-Null
  $fg=[LCap]::SetForegroundWindow($h)
  Start-Sleep -Milliseconds 700
  $r=New-Object LCap+RECT; [LCap]::GetWindowRect($h,[ref]$r) | Out-Null
  $w=$r.R-$r.L; $hh=$r.B-$r.T
  "launcher pid=$($l.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) fg=$fg"
  $bmp=New-Object System.Drawing.Bitmap $w,$hh
  $gr=[System.Drawing.Graphics]::FromImage($bmp)
  $gr.CopyFromScreen($r.L,$r.T,0,0,(New-Object System.Drawing.Size $w,$hh))
  $gr.Dispose()
  $bmp.Save('C:\Windows\Temp\cap_v58_launcher.png',[System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  Copy-Item -LiteralPath 'C:\Windows\Temp\cap_v58_launcher.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_v58_launcher.png' -Force
  'launcher cap copied'
}
