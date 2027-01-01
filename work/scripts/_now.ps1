$ErrorActionPreference='SilentlyContinue'
Add-Type -AssemblyName System.Drawing
$b=New-Object Drawing.Bitmap 3840,1920
$g=[Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0,0,0,0,$b.Size)
$b.Save('C:\Windows\Temp\ui_now2.png')
$g.Dispose();$b.Dispose()
$p=Get-Process GameApp
"pid=$($p.Id) resp=$($p.Responding) ws=$($p.WorkingSet64)"
$h=$p.MainWindowHandle
"hwnd=$h title=$($p.MainWindowTitle)"
