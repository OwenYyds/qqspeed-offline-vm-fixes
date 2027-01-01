$p = Get-Process -Id 11136 -ErrorAction SilentlyContinue
if ($p) { $p | Select-Object Id,ProcessName,MainWindowTitle,MainWindowHandle,Responding,CPU,WorkingSet64,StartTime | Format-List | Out-String | Write-Output } else { Write-Output 'process gone' }
Write-Output "=== child procs ==="
Get-CimInstance Win32_Process -Filter "ParentProcessId=11136" | Select-Object ProcessId,Name,CommandLine | Format-List | Out-String | Write-Output
Write-Output "=== all listening ==="
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.OwningProcess -eq 11136 -or $_.LocalPort -in 27015,27016,3306 } | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== mysql80 ==="
(Get-Service MySQL80).Status
Write-Output "=== log now ==="
$log = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
