$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launcher pid=$($p.Id)"
Start-Sleep -Seconds 4
Get-Process -Id $p.Id -ErrorAction SilentlyContinue | ForEach-Object { "alive title=[$($_.MainWindowTitle)] hwnd=$($_.MainWindowHandle.ToInt64())" }
