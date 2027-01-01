"=== dumps dir ==="
Get-ChildItem 'C:\Games\QQSpeed\dumps' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 8 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
"=== CrashSight / crash dirs ==="
Get-ChildItem 'C:\Games\QQSpeed','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming' -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'crash|dump|Crash' } | ForEach-Object { $_.FullName }
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Directory | ForEach-Object { $_.Name }
"=== files modified since 00:54 in game root (non-logs) ==="
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-20) } | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
"=== WER queue ==="
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportQueue' -Directory -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 5 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Name)" }
"=== plain log now ==="
$fi=Get-Item 'C:\Windows\Temp\game_plain.log'; "size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss'))"
"=== Monitor log tail ==="
Get-Content 'C:\Games\QQSpeed\QQ飞车单机版\monitor.log' -Tail 4 -ErrorAction SilentlyContinue
