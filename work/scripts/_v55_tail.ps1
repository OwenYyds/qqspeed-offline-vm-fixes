$c = Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8
"lines=$($c.Count)"
$c | Select-Object -Last 6
$c | Select-String -Pattern 'Delay Because Not Rec' | Measure-Object | ForEach-Object { "delay_lines=$($_.Count)" }
$c | Select-String -Pattern 'ProcessLogin|CResponseLoginPara|INJECT' | Select-Object -Last 4 | ForEach-Object { $_.Line }
Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)]" }
