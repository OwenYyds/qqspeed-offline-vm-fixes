$ErrorActionPreference='Continue'
"=== QQSpeed processes (with parent) ==="
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like 'C:\Games\QQSpeed\*' } | ForEach-Object {
  "{0} parent={1} name={2} start={3} cmd={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,$_.CreationDate,$_.CommandLine
}
"=== agent scheduled tasks ==="
Get-ScheduledTask -TaskName 'agent_*' -ErrorAction SilentlyContinue | ForEach-Object { "{0} state={1} lastRun={2} lastResult={3} action={4}" -f $_.TaskName,$_.State,$_.LastRunTime,$_.LastTaskResult,($_.Actions.Execute + ' ' + $_.Actions.Arguments) }
"=== mysql.ini ==="
Get-Content -LiteralPath 'C:\Games\QQSpeed\服务器\bin\mysql.ini' -Encoding UTF8 -ErrorAction SilentlyContinue | Out-String
"=== mysql threads/processlist ==="
$env:MYSQL_PWD='123456'
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp -h127.0.0.1 -P3306 -uroot --table --execute="SHOW STATUS LIKE 'Threads_connected'; SHOW VARIABLES LIKE 'max_connections'; SELECT ID,USER,HOST,DB,COMMAND,TIME,STATE FROM information_schema.PROCESSLIST ORDER BY ID;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
"=== server logs list ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 6 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"=== log 015929 head/tail ==="
$lf = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Where-Object { $_.Name -like '202612260159*' } | Select-Object -First 1
if ($lf) {
  $fs=[IO.File]::Open($lf.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $lines=$t -split "`r?`n"; "file=$($lf.Name) lines=$($lines.Count)"; ($lines | Select-Object -First 25) -join "`n"; "..."; ($lines | Select-Object -Last 10) -join "`n"
  Copy-Item -LiteralPath $lf.FullName -Destination '\\Mac\TXtrash\work\logs\server_log_015929.txt' -Force
}
