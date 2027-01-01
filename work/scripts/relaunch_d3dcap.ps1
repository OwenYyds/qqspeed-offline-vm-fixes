$ErrorActionPreference = "Continue"
$share = "\\Mac\Home\Downloads\PJs\TXtrash"
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '点这个*' } | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$d = 'C:\Games\QQSpeed\QQ飞车单机版'
$dst = "$d\Releasephysx27_64\libtcmalloc_minimal.dll"
Copy-Item -LiteralPath "$share\work\tests\libtcmalloc_minimal_full.dll" -Destination $dst -Force
Write-Output ("installed " + (Get-Item $dst).Length + " " + (Get-FileHash $dst -Algorithm SHA256).Hash)
Remove-Item 'C:\Windows\Temp\archhook.log','C:\Windows\Temp\d3dcap.log','C:\Windows\Temp\d3dcap_now.txt','C:\Windows\Temp\game_plain.log' -ErrorAction SilentlyContinue
Remove-Item 'C:\Windows\Temp\game_cap*.bmp' -ErrorAction SilentlyContinue
Write-Output "--- listen ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "listen $($_.LocalAddress):$($_.LocalPort) pid=$($_.OwningProcess)" }
$p = Start-Process -FilePath "$d\点这个 别乱点.exe" -WorkingDirectory $d -PassThru
Write-Output ("started launcher pid=" + $p.Id)
Start-Sleep -Seconds 22
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { Write-Output ("GameApp pid=" + $g.Id + " wsMB=" + [int]($g.WorkingSet64/1MB) + " threads=" + $g.Threads.Count + " responding=" + $g.Responding) } else { Write-Output "no GameApp" }
Write-Output "--- d3dcap.log ---"
if (Test-Path 'C:\Windows\Temp\d3dcap.log') { Get-Content 'C:\Windows\Temp\d3dcap.log' | Select-Object -Last 20 } else { Write-Output "no d3dcap.log" }
Write-Output "--- archhook tail ---"
if (Test-Path 'C:\Windows\Temp\archhook.log') { Get-Content 'C:\Windows\Temp\archhook.log' | Select-Object -Last 15 }
