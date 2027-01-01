Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v160_now.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v160_now.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v160c_now.png' -Force
Get-Process GameApp | ForEach-Object { 'GameApp pid=' + $_.Id + ' ws=' + [int]($_.WorkingSet64/1MB) + ' resp=' + $_.Responding }
'shot done'
