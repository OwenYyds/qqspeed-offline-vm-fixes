$ErrorActionPreference='SilentlyContinue'
$out=@()
$out += '--- archhook tail ---'
$out += Get-Content 'C:\Windows\Temp\archhook.log' -Tail 25
$out += '--- game_plain tail ---'
$out += Get-Content 'C:\Windows\Temp\game_plain.log' -Tail 15
$out += '--- procs ---'
$out += Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)]" }
$out | Set-Content 'Y:\work\evidence\vm_tail.txt' -Encoding UTF8
