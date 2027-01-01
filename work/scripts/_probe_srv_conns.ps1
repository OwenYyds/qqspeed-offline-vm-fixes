$p = Get-Process -Id 11136 -ErrorAction SilentlyContinue
if ($p) { Write-Output ("cpu=" + $p.CPU + " ws=" + $p.WorkingSet64 + " threads=" + $p.Threads.Count + " handles=" + $p.HandleCount) } else { Write-Output 'gone' }
Write-Output "=== tcp conns pid 11136 ==="
Get-NetTCPConnection -OwningProcess 11136 -ErrorAction SilentlyContinue | Select-Object State,LocalAddress,LocalPort,RemoteAddress,RemotePort | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== try connect 27015 ==="
try { $c = New-Object System.Net.Sockets.TcpClient; $iar=$c.BeginConnect('127.0.0.1',27015,$null,$null); if ($iar.AsyncWaitHandle.WaitOne(1500)) { $c.EndConnect($iar); Write-Output 'CONNECT_OK' } else { Write-Output 'CONNECT_TIMEOUT' }; $c.Close() } catch { Write-Output ("CONNECT_ERR " + $_.Exception.Message) }
Write-Output "=== log ==="
$log = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite'); $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936)); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close(); Write-Output $txt
