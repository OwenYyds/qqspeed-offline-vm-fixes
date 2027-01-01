$f='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
$idx = @(); for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match '^\[5204\]'){ $idx += $i } }
"5204 lines: count=$($idx.Count) first=$($idx[0]+1) last=$($idx[-1]+1)"
"--- first 12 [5204] lines ---"
$idx | Select-Object -First 12 | ForEach-Object { "{0}: {1}" -f ($_+1), $lines[$_].Substring(0,[Math]::Min(180,$lines[$_].Length)) }
"--- [5204] lines 5520..5665 ---"
$idx | Where-Object { $_ -ge 5519 -and $_ -lt 5665 } | ForEach-Object { "{0}: {1}" -f ($_+1), $lines[$_].Substring(0,[Math]::Min(180,$lines[$_].Length)) }
"=== Logs dir recent ==="
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -File | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-15) } | Sort-Object LastWriteTime | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
"=== proc 5204 ==="
Get-Process -Id 5204 -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) name=$($_.ProcessName) start=$($_.StartTime) wsMB=$([int]($_.WorkingSet64/1MB))" }
"=== all GameApp-ish procs ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed' } | ForEach-Object { "{0} ppid={1} name={2} start={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,$_.CreationDate }
"=== evt last 30m ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-30)} -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 1000,1001,1002 } | ForEach-Object { "EVT $($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) " + (($_.Message -replace "`r?`n",' ').Substring(0,[Math]::Min(220,$_.Message.Length))) }
