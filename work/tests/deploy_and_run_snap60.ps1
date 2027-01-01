Get-Process -Name GameApp -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 600
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new.dll' -Destination (Join-Path $rd 'libtcmalloc_minimal.dll') -Force
Set-Content -LiteralPath 'C:\Windows\Temp\fix_device.txt' -Value '4' -Encoding ASCII
foreach ($f in 'archhook.log','render.log','dbg.log','snap.log') { $p=Join-Path 'C:\Windows\Temp' $f; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } }
$p = Start-Process -FilePath (Join-Path $rd 'GameApp.exe') -WorkingDirectory $rd -PassThru
"started pid=$($p.Id)"
Start-Sleep -Seconds 60
$q=Get-Process -Id $p.Id -ErrorAction SilentlyContinue
if($q){"ALIVE threads=$($q.Threads.Count) wsh=$([int]($q.WorkingSet64/1MB))"} else {"DEAD exit=$($p.ExitCode)"}
foreach ($f in 'snap.log','render.log','archhook.log','dbg.log') { $p=Join-Path 'C:\Windows\Temp' $f; if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\diag_' + $f) -Force; "copied $f" } }
