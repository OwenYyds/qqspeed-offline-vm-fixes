"=== Logs dir ==="
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Logs' | Sort-Object LastWriteTime | Select-Object -Last 8 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
"=== recent dmp ==="
Get-ChildItem 'C:\Games\QQSpeed','C:\Windows\Temp','C:\Users\owen\AppData\Local\CrashDumps','C:\ProgramData\Microsoft\Windows\WER\ReportQueue' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '\.(dmp|mdmp)$' -and $_.LastWriteTime -gt (Get-Date).AddMinutes(-30) } | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" }
"=== GameApp procs ==="
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe'" | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) start=$($_.CreationDate)" }
"=== monitor.log tail ==="
Get-Content 'C:\Games\QQSpeed\QQ飞车单机版\monitor.log' -Encoding Default -ErrorAction SilentlyContinue | Select-Object -Last 12
"=== snap.log tail ==="
Get-Content 'C:\Windows\Temp\snap.log' -Encoding Default -ErrorAction SilentlyContinue | Select-Object -Last 8
"=== archhook tail ==="
Get-Content 'C:\Windows\Temp\archhook.log' -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 15 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
