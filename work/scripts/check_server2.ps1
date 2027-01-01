$ErrorActionPreference='Continue'
"=== time " + (Get-Date -Format 'HH:mm:ss') + " ==="
"QQSpeed procs:"
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'C:\Games\QQSpeed\*' } | ForEach-Object { "{0} parent={1} name={2} start={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,$_.CreationDate }
"listening:"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "{0}:{1} pid={2}" -f $_.LocalAddress,$_.LocalPort,$_.OwningProcess }
$lf = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest log: $($lf.Name)"
$fs=[IO.File]::Open($lf.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n" | Where-Object { $_ -ne '' }
"lines=$($lines.Count)"
($lines | Select-Object -Last 12) -join "`n"
Copy-Item -LiteralPath $lf.FullName -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\logs\server_log_latest.txt' -Force
$env:MYSQL_PWD='123456'
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SELECT DB, COUNT(*) AS conns FROM information_schema.PROCESSLIST GROUP BY DB;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
