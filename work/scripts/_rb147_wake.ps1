Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W32W {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
}
"@
$c=[W32W]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [W32W]::ShowWindow($c,0) | Out-Null }
[W32W]::SetCursorPos(900,300); Start-Sleep -Milliseconds 200
[W32W]::SetCursorPos(905,305); Start-Sleep -Milliseconds 200
[W32W]::SetCursorPos(900,300); Start-Sleep -Milliseconds 500
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v147_wake.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v147_wake.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v147_wake.png' -Force
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($gp){ $gp.Refresh(); 'gameapp alive=' + (-not $gp.HasExited) + ' ws=' + [int]($gp.WorkingSet64/1MB) + ' resp=' + $gp.Responding } else { 'GAMEAPP GONE' }
'shot done'
