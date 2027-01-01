Add-Type -AssemblyName System.Drawing
$bmp=New-Object System.Drawing.Bitmap 1280,600
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 1280,600))
$gr.Dispose(); $bmp.Save('C:\Windows\Temp\cap_scr_only.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); 'SCR_OK'
