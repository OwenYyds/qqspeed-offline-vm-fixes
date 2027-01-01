Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("{0} pid={1} start={2}" -f $_.ProcessName,$_.Id,$_.StartTime.ToString('HH:mm:ss')) }
Get-Process | Where-Object { $_.ProcessName -match '点|启动|Launcher|Svr|Server' } | ForEach-Object { Write-Output ("OTHER {0} pid={1} start={2} path={3}" -f $_.ProcessName,$_.Id,$_.StartTime.ToString('HH:mm:ss'),$_.Path) }
Write-Output "=== done"
