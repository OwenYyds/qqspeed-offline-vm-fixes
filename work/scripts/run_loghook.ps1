$d='C:\Games\QQSpeed\QQ飞车单机版'
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '*别乱点*' } | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
Copy-Item '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_full.dll' "$d\Releasephysx27_64\libtcmalloc_minimal.dll" -Force
$f=Get-Item "$d\Releasephysx27_64\libtcmalloc_minimal.dll"
"installed size=$($f.Length) sha=$((Get-FileHash $f.FullName -Algorithm SHA256).Hash)"
Remove-Item 'C:\Windows\Temp\archhook.log','C:\Windows\Temp\game_plain.log','C:\Windows\Temp\ace_stub.log' -ErrorAction SilentlyContinue
$p=Start-Process -FilePath "$d\点这个 别乱点.exe" -WorkingDirectory $d -PassThru
"started launcher pid=$($p.Id)"
Start-Sleep -Seconds 18
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding)" } else { "no GameApp" }
if(Test-Path 'C:\Windows\Temp\archhook.log'){ Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'game log hook|native hooks' | ForEach-Object { $_.Line } }
