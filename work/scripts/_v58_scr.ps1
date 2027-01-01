$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
"screen=$($b.Width)x$($b.Height)"
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen($b.X,$b.Y,0,0,$b.Size)
$gr.Dispose()
$bmp.Save('C:\Windows\Temp\cap_scr.png',[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_scr.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_v58_scr.png' -Force
'scr copied'
