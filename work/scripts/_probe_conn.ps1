$s = 'C:\Games\QQSpeed\服务器\bin\Logs'
$log = Get-ChildItem -LiteralPath $s | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"log=" + $log.Name + " len=" + $log.Length + " mtime=" + $log.LastWriteTime
$before = (Get-Content -LiteralPath $log.FullName -Encoding Default).Count
"lines_before=$before"
$c = New-Object System.Net.Sockets.TcpClient
$ok = $c.ConnectAsync('127.0.0.1',27015).Wait(3000)
"connect_ok=$ok"
Start-Sleep -Milliseconds 500
if ($ok) { $c.Close() }
Start-Sleep -Milliseconds 800
$after = (Get-Content -LiteralPath $log.FullName -Encoding Default).Count
"lines_after=$after"
Get-Content -LiteralPath $log.FullName -Encoding Default -Tail 6 | Out-String
"=== firewall rules Speed127.0.0.1"
netsh advfirewall firewall show rule name="Speed127.0.0.1" | Out-String
"=== netstat 27015/27016"
Get-NetTCPConnection -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Group-Object State,OwningProcess | Select-Object Count,Name | Format-Table -AutoSize | Out-String
