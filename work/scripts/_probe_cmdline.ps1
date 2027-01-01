Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|offline|点我|环境|mysql|tcmalloc|QQSpeedLauncher|QQSpeedMonitor|ChatBrowser' } | ForEach-Object { Write-Output ("{0} pid={1} ppid={2} :: {3}" -f $_.Name,$_.ProcessId,$_.ParentProcessId,$_.CommandLine) }
Write-Output "=== done"
