$ErrorActionPreference='Continue'
'=== CLEAN DEPLOY v49 (NO CLICKS) ==='
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { "kill launcher pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new.dll' -Destination (Join-Path $rd 'libtcmalloc_minimal.dll') -Force
'installed archhook sha=' + (Get-FileHash (Join-Path $rd 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash
Set-Content -LiteralPath 'C:\Windows\Temp\fix_device.txt' -Value '4' -Encoding ASCII
foreach($f in 'archhook.log','render.log','dbg.log','snap.log','d3dcap.log','game_plain.log','game.log'){ $p=Join-Path 'C:\Windows\Temp' $f; if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue} }
'server listen: ' + ((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "$($_.LocalPort)=$($_.OwningProcess)" }) -join ' ')
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss'); NO CLICK SENT"
Start-Sleep -Seconds 8
Get-Process -Name GameApp,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
'DONE: waiting for user manual clicks'
