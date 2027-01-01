$ErrorActionPreference = 'Continue'
$exe = 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
$wd = Split-Path -Parent $exe
$logDir = Join-Path $wd 'Logs'
$before = @(Get-ChildItem -LiteralPath $logDir -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
"whoami=" + (whoami) + " elevated=" + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
"existing QQSpeed procs:"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*' } | Select-Object Id,ProcessName | Format-Table -AutoSize | Out-String
$p = Start-Process -FilePath $exe -WorkingDirectory $wd -PassThru
"started server pid=" + $p.Id + " at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 5
Get-Process -Id $p.Id -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,Responding,MainWindowTitle | Format-List | Out-String
"sleeping 110s for server init..."
Start-Sleep -Seconds 110
"=== time " + (Get-Date -Format 'HH:mm:ss') + " ==="
"processes:"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*' } | Select-Object Id,ProcessName,Responding,@{n='MB';e={[int]($_.WorkingSet64/1MB)}},StartTime | Format-Table -AutoSize | Out-String
"listening ports 27015/27016:"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String
$new = @(Get-ChildItem -LiteralPath $logDir -File -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.FullName } | Sort-Object LastWriteTime -Descending)
if ($new.Count -eq 0) { "no new log file yet"; $new = @(Get-ChildItem -LiteralPath $logDir -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1) }
if ($new.Count -gt 0) {
  $lf = $new[0]
  "newest log: $($lf.Name) size=$($lf.Length) mtime=$($lf.LastWriteTime)"
  $fs = [IO.File]::Open($lf.FullName, 'Open', 'Read', 'ReadWrite')
  $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936))
  $txt = $sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $lines = $txt -split "`r?`n"
  "total log lines: $($lines.Count)"
  "--- last 45 lines (GBK decoded) ---"
  ($lines | Select-Object -Last 45) -join "`n"
  Copy-Item -LiteralPath $lf.FullName -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\logs\server_log_after_db_replace.txt' -Force
}
"mysql threads:"
$env:MYSQL_PWD='123456'
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SHOW STATUS LIKE 'Threads_connected'; SELECT DB, COUNT(*) AS conns FROM information_schema.PROCESSLIST GROUP BY DB;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
