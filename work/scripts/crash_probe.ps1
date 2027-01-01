$ErrorActionPreference='Continue'
"=== time " + (Get-Date -Format 'HH:mm:ss') + " ==="
"--- qqspeed procs ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat|crash' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3} start={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB),$_.CreationDate }
"--- Application errors (last 30 min) ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Level=2; StartTime=(Get-Date).AddMinutes(-30)} -ErrorAction SilentlyContinue | Select-Object -First 10 TimeCreated,ProviderName,Id,Message | Format-List | Out-String
"--- WER events ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='Windows Error Reporting'; StartTime=(Get-Date).AddMinutes(-30)} -ErrorAction SilentlyContinue | Select-Object -First 6 TimeCreated,Id,Message | Format-List | Out-String
"--- WER report dirs ---"
Get-ChildItem -Path 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive','C:\ProgramData\Microsoft\Windows\WER\ReportQueue','C:\Users\owen\AppData\Local\Microsoft\Windows\WER\ReportArchive' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'GameApp|QQSpeed|点' -or $_.LastWriteTime -gt (Get-Date).AddMinutes(-30) } | Sort-Object LastWriteTime -Descending | Select-Object -First 10 FullName,LastWriteTime | Format-Table -AutoSize | Out-String
"--- CrashDumps ---"
Get-ChildItem -Path 'C:\Users\owen\AppData\Local\CrashDumps','C:\Windows\Minidump','C:\ProgramData\Microsoft\Windows\WER' -Recurse -Include '*.dmp','Report.wer' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-30) } | Select-Object -First 15 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- recent files under QQSpeed game dir (last 15 min) ---"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Sort-Object LastWriteTime -Descending | Select-Object -First 25 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String
