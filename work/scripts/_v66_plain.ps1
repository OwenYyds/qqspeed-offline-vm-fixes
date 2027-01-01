$ErrorActionPreference='SilentlyContinue'
Copy-Item 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_v66.log' -Force
Copy-Item 'C:\Games\QQSpeed\服务器\bin\Logs\20261227122050_log.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_v66.txt' -Force -ErrorAction SilentlyContinue
$o=@()
$o += Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'DEC437|TK437|WRAP437|ENC437' -Encoding ascii | ForEach-Object { $_.Line } | Select-Object -Last 14
$o += '--- proc ---'
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) wsMB=$([int]($_.WS/1MB)) start=$($_.StartTime.ToString('HH:mm:ss'))" }
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v66_probe.txt' -Encoding UTF8
