Write-Output '=== relevant processes ==='
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'QQSpeed|GameApp|offline_server|redis|Chat|Monitor|tcpproxy|launcher|点我' } | ForEach-Object {
  "{0} pid={1} ppid={2} start={3:HH:mm:ss} path={4}" -f $_.Name,$_.ProcessId,$_.ParentProcessId,$_.CreationDate,$_.ExecutablePath
}
Write-Output '=== server logs ==='
$d='C:\Program Files\QQSpeedOffline\bin\Logs'
if(Test-Path $d){ Get-ChildItem $d | Sort-Object LastWriteTime -Descending | Select-Object -First 5 | ForEach-Object { "{0} {1} {2:yyyy-MM-dd HH:mm:ss}" -f $_.Name,$_.Length,$_.LastWriteTime } }
Write-Output '=== conns 27015/27016 non-timewait ==='
Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $_.RemotePort -in 27015,27016 -or $_.LocalPort -in 27015,27016 } | Where-Object { $_.State -ne 'TimeWait' } | ForEach-Object { $pn=''; try{$pn=(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}catch{}; "{0}:{1} -> {2}:{3} {4} pid={5} {6}" -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.State,$_.OwningProcess,$pn }
Write-Output '=== firewall Speed rules count ==='
(Get-NetFirewallRule -DisplayName 'Speed127.0.0.1' -ErrorAction SilentlyContinue | Measure-Object).Count
Write-Output '=== server pid & listeners ==='
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016,27025 } | ForEach-Object { $pn=''; try{$pn=(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}catch{}; "listen {0}:{1} pid={2} {3}" -f $_.LocalAddress,$_.LocalPort,$_.OwningProcess,$pn }
