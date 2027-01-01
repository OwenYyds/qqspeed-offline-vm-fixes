$ErrorActionPreference='Continue'
'=== processes ==='
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|启动服务器|Monitor|tcpproxy|mysqld|redis|HPSocket|python|node|WebView' } | ForEach-Object {
  "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) name=$($_.Name) session=$($_.SessionId) start=$($_.CreationDate) cmd=$($_.CommandLine)"
}
'=== listeners ==='
Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -in 27015,27016,3306,6379,27025,8081 } | ForEach-Object { "listen $($_.LocalAddress):$($_.LocalPort) pid=$($_.OwningProcess)" }
'=== connections to 27015/27016 ==='
Get-NetTCPConnection | Where-Object { $_.LocalPort -in 27015,27016,27025 -or $_.RemotePort -in 27015,27016,27025 } | ForEach-Object {
  $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue
  "$($_.State) local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) pid=$($_.OwningProcess) proc=$($p.ProcessName)"
}
'=== firewall rules mentioning QQ/27015/127 ==='
Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'QQ|27015|27016|封|ban|limit|speed|飞车' } | ForEach-Object { "rule: $($_.Name) | $($_.DisplayName) | $($_.Enabled) | $($_.Action) | $($_.Direction)" }
'=== firewall address filters block 127.0.0.1 ==='
Get-NetFirewallAddressFilter -ErrorAction SilentlyContinue | Where-Object { $_.RemoteAddress -contains '127.0.0.1' -or $_.LocalAddress -contains '127.0.0.1' } | Select-Object -First 20 | ForEach-Object { "addrfilter: local=$($_.LocalAddress -join ',') remote=$($_.RemoteAddress -join ',')" }
