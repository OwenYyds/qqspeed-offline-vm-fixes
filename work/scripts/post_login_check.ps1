$ErrorActionPreference='Continue'
"=== time " + (Get-Date -Format 'HH:mm:ss') + " ==="
"--- processes ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"--- server log tail ---"
$lf = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"log: $($lf.Name)"
$fs=[IO.File]::Open($lf.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n" | Where-Object { $_ -ne '' }
"lines=$($lines.Count)"; ($lines | Select-Object -Last 15) -join "`n"
Copy-Item -LiteralPath $lf.FullName -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\logs\server_log_latest.txt' -Force
"--- Errors dir newest ---"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Errors' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- launcher/game logs newest ---"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -Include '*.log','*.txt','*.dmp' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Sort-Object LastWriteTime -Descending | Select-Object -First 12 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- Application event log errors last 10 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Level=2; StartTime=(Get-Date).AddMinutes(-15)} -ErrorAction SilentlyContinue | Select-Object -First 6 TimeCreated,ProviderName,Id,Message | Format-List | Out-String
