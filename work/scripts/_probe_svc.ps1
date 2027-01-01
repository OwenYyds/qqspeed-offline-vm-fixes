Get-Process | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*服务器*' -or $_.ProcessName -match '点我' } | ForEach-Object { Write-Output ("PROC {0} pid={1} path={2}" -f $_.ProcessName,$_.Id,$_.Path) }
Write-Output '--- netstat 27015/27016'
netstat -ano | Select-String ':27015|:27016'
Write-Output '--- firewall rules match'
Get-NetFirewallRule | Where-Object { $_.DisplayName -match 'Speed|TCP|IP|\\u9650' } | Select-Object -First 20 | ForEach-Object { Write-Output ("{0} | {1} | {2} | {3}" -f $_.DisplayName,$_.Direction,$_.Action,$_.Enabled) }
Write-Output "=== done"
