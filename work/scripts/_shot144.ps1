Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap 3840,1920
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save("C:\Windows\Temp\full144.png",[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath "C:\Windows\Temp\full144.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v144_full.png" -Force
"shot full " + (Get-Item "C:\Windows\Temp\full144.png").Length
