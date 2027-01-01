$ErrorActionPreference='SilentlyContinue'
$out=@()
$out += '--- GameApp events ---'
$out += (Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-15)} | Where-Object { $_.Message -match 'GameApp|ucrtbase|Top-Kart' } | Select-Object -First 4 | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + ' ' + ($_.Message -replace "`r?`n",' ').Substring(0,[Math]::Min(400,($_.Message -replace "`r?`n",' ').Length)) })
$out += '--- archhook tail 8 ---'
$out += (Get-Content 'C:\Windows\Temp\archhook.log' -Tail 8)
$out += '--- procs ---'
$out += (Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB))" })
$out += '--- agent out ---'
$out += (Get-Content 'C:\Windows\Temp\agent_out.txt' -ErrorAction SilentlyContinue | Select-Object -Last 12)
$out | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_ev63.txt' -Encoding UTF8
