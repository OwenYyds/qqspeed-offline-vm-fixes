$ErrorActionPreference='Continue'
$p=Get-Process -Id 11472 -ErrorAction SilentlyContinue
if($p){ Write-Output ("pid=" + $p.Id + " cpu=" + $p.CPU + " ws=" + $p.WorkingSet64 + " threads=" + $p.Threads.Count + " title=" + $p.MainWindowTitle + " responding=" + $p.Responding) } else { Write-Output "pid 11472 gone" }
Write-Output "=== conns ==="
Get-NetTCPConnection -OwningProcess 11472 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,State,RemoteAddress,RemotePort | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== all QQS processes ==="
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*QQSpeed*' } | Select-Object ProcessId,Name,CreationDate | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== srv log mtime ==="
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
Write-Output "=== windows ==="
Get-Process | Where-Object { $_.MainWindowTitle -ne '' } | Select-Object Id,ProcessName,MainWindowTitle | Format-Table -AutoSize | Out-String | Write-Output
