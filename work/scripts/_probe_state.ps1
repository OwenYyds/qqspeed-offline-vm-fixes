$g = 'C:\Games\QQSpeed\QQ飞车单机版'
$s = 'C:\Games\QQSpeed\服务器'
"=== processes"
Get-Process GameApp,QQSpeedChatBrowser,QQSpeedMonitor,msedge,tcpproxy -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,StartTime,@{n='WS_MB';e={[int]($_.WorkingSet64/1MB)}} | Format-Table -AutoSize | Out-String
"=== server dir"
Get-ChildItem -LiteralPath $s -Force | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"=== server bin (top)"
Get-ChildItem -LiteralPath "$s\bin" -Force | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"=== game Releasephysx27_64 dlls matching tcmalloc/archhook"
Get-ChildItem -LiteralPath "$g\Releasephysx27_64" -Force | Where-Object { $_.Name -match 'tcmalloc|archhook|bak|orig|\.dll$' } | Sort-Object LastWriteTime -Descending | Select-Object -First 25 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"=== game root files (top 40 by time)"
Get-ChildItem -LiteralPath $g -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 40 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"=== newest server logs"
$logs = Get-ChildItem -LiteralPath "$s\bin\Logs" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3
$logs | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
if ($logs) { "--- " + $logs[0].FullName; Get-Content -LiteralPath $logs[0].FullName -Tail 40 -Encoding Default | Out-String }
"=== archhook cfg"
Get-ChildItem -LiteralPath 'C:\Windows\Temp' -Filter 'archhook*' -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
if (Test-Path 'C:\Windows\Temp\archhook.cfg') { Get-Content 'C:\Windows\Temp\archhook.cfg' | Out-String }
