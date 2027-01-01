$ErrorActionPreference='SilentlyContinue'
$o=@()
$o += '--- procs ---'
$o += Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) start=$($_.StartTime.ToString('HH:mm:ss'))" }
$o += '--- archhook 437 lines ---'
$o += Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'TK437|ENC437|WRAP437|WRAPCHK #|RAWSEND #|RGS #|GSS #' -Encoding ascii | ForEach-Object { $_.Line } | Select-Object -Last 40
$o += '--- archhook tail ---'
$o += Get-Content 'C:\Windows\Temp\archhook.log' -Tail 12
$pl='C:\Windows\Temp\game_plain.log'
$fi=Get-Item $pl
$o += "--- plain size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss')) ---"
$o += '--- plain 437/backpack lines ---'
$o += Select-String -Path $pl -Pattern '437|背包|车库|Garage|Avatar\[|SetAvatarInfo|CrashSight|ERROR|Error' -Encoding Default | ForEach-Object { "$($_.LineNumber): $($_.Line)" } | Select-Object -Last 40
$o += '--- plain tail ---'
$o += Get-Content $pl -Tail 15 -Encoding Default
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v64_probe.txt' -Encoding UTF8
