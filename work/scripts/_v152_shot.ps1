Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CS { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n); }
"@
$c=[CS]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [CS]::ShowWindow($c,0) | Out-Null }
Start-Sleep -Milliseconds 300
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v152e.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v152e.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v152e.png' -Force
'shot v152e'
