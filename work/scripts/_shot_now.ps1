Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
Write-Output ("screen=$($b.Width)x$($b.Height)")
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save('C:\Windows\Temp\desk_now.png',[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\desk_now.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\desk_now.png' -Force
Write-Output "saved"
