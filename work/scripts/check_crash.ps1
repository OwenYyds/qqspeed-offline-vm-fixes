$ErrorActionPreference='SilentlyContinue'
"NOW " + (Get-Date -Format 'HH:mm:ss')
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "ALIVE pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB threads=$($_.Threads.Count) start=$($_.StartTime.ToString('HH:mm:ss')) title=[$($_.MainWindowTitle)] resp=$($_.Responding)" }
"--- Application Error/WER last 30 min ---"
$since=(Get-Date).AddMinutes(-30)
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001,1002; StartTime=$since} -ErrorAction SilentlyContinue | Select-Object -First 12 | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + " ID=" + $_.Id + " " + ($_.Message -replace "`r?`n"," | ") }
"--- System WER ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=1000,1001; StartTime=$since} -ErrorAction SilentlyContinue | Select-Object -First 6 | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + " ID=" + $_.Id + " " + ($_.Message -replace "`r?`n"," | ") }
"--- WER queue ---"
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue','C:\ProgramData\Microsoft\Windows\WER\ReportArchive','C:\Users\owen\AppData\Local\CrashDumps' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 12 | ForEach-Object { $_.FullName + " " + $_.LastWriteTime.ToString('HH:mm:ss') + " size=" + $_.Length }
"--- logs times ---"
Get-ChildItem C:\Windows\Temp\archhook.log,C:\Windows\Temp\render.log,C:\Windows\Temp\dbg.log,C:\Windows\Temp\snap.log -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + " " + $_.Length + " " + $_.LastWriteTime.ToString('HH:mm:ss') }
