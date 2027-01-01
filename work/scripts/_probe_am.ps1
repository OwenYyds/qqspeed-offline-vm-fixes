$ErrorActionPreference='SilentlyContinue'
"--- time: " + (Get-Date -Format 'HH:mm:ss')
$os=Get-CimInstance Win32_OperatingSystem
"FreeGB={0:N2} CommittedGB={1:N2}" -f ($os.FreePhysicalMemory/1MB),(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1MB)
Get-Process GameApp,QQSpeedMonitor,'点这个 别乱点','点我启动服务器 别乱点' | ForEach-Object { "pid=$($_.Id) name=$($_.ProcessName) ws=$([int]($_.WorkingSet64/1MB))MB start=$($_.StartTime.ToString('MM-dd HH:mm:ss')) title=$($_.MainWindowTitle)" }
"firewall Speed=" + (Get-NetFirewallRule -DisplayName 'Speed*' | Measure-Object).Count
$d=Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 3
$d | ForEach-Object { "log=$($_.Name) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('MM-dd HH:mm:ss'))" }
"cfg tcpLimit: " + ((Get-Content 'C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml' -Encoding UTF8 | Select-String 'tcpLimit' -Context 0,3) -join ' | ')
"plain size=" + (Get-Item 'C:\Windows\Temp\game_plain.log').Length + " mtime=" + (Get-Item 'C:\Windows\Temp\game_plain.log').LastWriteTime.ToString('HH:mm:ss')
Get-NetTCPConnection -State Established | Where-Object { $_.LocalPort -in 27015,27016 -or $_.RemotePort -in 27015,27016 } | ForEach-Object { "est $($_.LocalAddress):$($_.LocalPort) -> $($_.RemoteAddress):$($_.RemotePort) pid=$($_.OwningProcess)" }
