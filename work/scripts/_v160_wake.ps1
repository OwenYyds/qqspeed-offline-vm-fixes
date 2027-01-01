Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W32W160 {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int n);
}
"@
$c=[W32W160]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [W32W160]::ShowWindow($c,0) | Out-Null }
# wake display: move cursor
[W32W160]::SetCursorPos(900,300); Start-Sleep -Milliseconds 200
[W32W160]::SetCursorPos(905,305); Start-Sleep -Milliseconds 200
[W32W160]::SetCursorPos(900,300); Start-Sleep -Milliseconds 300
[W32W160]::mouse_event(1,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 100
[W32W160]::mouse_event(2,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Seconds 3
# try bring game window to foreground
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($gp){
  $gp.Refresh()
  $h = $gp.MainWindowHandle
  'gameapp pid=' + $gp.Id + ' hwnd=' + $h.ToInt64() + ' ws=' + [int]($gp.WorkingSet64/1MB) + ' resp=' + $gp.Responding + ' cpu=' + [int]$gp.CPU
  if($h -ne [IntPtr]::Zero){ [W32W160]::ShowWindowAsync($h,9) | Out-Null; [W32W160]::SetForegroundWindow($h) | Out-Null }
} else { 'GAMEAPP GONE' }
Start-Sleep -Seconds 2
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v160_wake.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v160_wake.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v160b_wake.png' -Force
'shot done'
