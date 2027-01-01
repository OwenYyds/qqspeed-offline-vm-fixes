$os=Get-CimInstance Win32_OperatingSystem
"TotalGB={0:N2} FreeGB={1:N2} CommitLimitGB={2:N2} CommittedGB={3:N2}" -f ($os.TotalVisibleMemorySize/1MB),($os.FreePhysicalMemory/1MB),($os.TotalVirtualMemorySize/1MB),(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1MB)
Get-Process GameApp,QQSpeedMonitor,'点我启动服务器 别乱点',点这个* -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) name=$($_.ProcessName) wsMB=$([int]($_.WorkingSet64/1MB)) privMB=$([int]($_.PrivateMemorySize64/1MB)) start=$($_.StartTime.ToString('HH:mm:ss'))" }
Get-PSDrive C | ForEach-Object { "C: freeGB={0:N1}" -f ($_.Free/1GB) }
