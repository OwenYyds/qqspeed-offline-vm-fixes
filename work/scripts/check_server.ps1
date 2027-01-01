'=== time ==='
Get-Date -Format 'HH:mm:ss'
'=== listening 27015/27016 ==='
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String
'=== recent processes (last 10 min) ==='
Get-CimInstance Win32_Process | Where-Object { $_.CreationDate -gt (Get-Date).AddMinutes(-10) } | Select-Object ProcessId,ParentProcessId,Name,@{n='MemMB';e={[int]($_.WorkingSetSize/1MB)}} | Sort-Object ProcessId | Format-Table -AutoSize | Out-String -Width 200
'=== server bin Logs latest ==='
$srvBin = Get-ChildItem 'C:\Games\QQSpeed' -Recurse -Filter 'mysql.ini' -File -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object { $_.Directory.FullName }
"server bin: $srvBin"
$logDir = Join-Path $srvBin 'Logs'
$log = Get-ChildItem -LiteralPath $logDir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$log | Select-Object Name,Length,LastWriteTime | Format-List | Out-String
if ($log) {
  $fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite')
  try {
    $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936))
    $text = $sr.ReadToEnd()
    $sr.Close()
  } finally { $fs.Close() }
  "--- log tail ---"
  $lines = $text -split "`r?`n"
  ($lines | Select-Object -Last 25) -join "`n"
}
'=== mysql connections ==='
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SHOW GLOBAL STATUS WHERE Variable_name IN ('Threads_connected','Max_used_connections'); SELECT COUNT(*) FROM player.baseinfo; SELECT COUNT(*) FROM player.player; SELECT Uin,Name,Password,IP,isban FROM user.user;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
