$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
Get-CimInstance Win32_Process | Where-Object {$_.ProcessId -eq 1164 -or $_.Name -match 'proxy|proxy|GameApp|服务器|启动|monitor|ping'} | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) name=$($_.Name) exe=$($_.ExecutablePath) cmd=$($_.CommandLine)" }
Get-NetTCPConnection -OwningProcess 1164 -ErrorAction SilentlyContinue | ForEach-Object { "conn {0}:{1}->{2}:{3} {4}" -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.State }
