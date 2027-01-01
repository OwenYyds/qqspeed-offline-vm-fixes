$os=Get-CimInstance Win32_OperatingSystem
"before: FreeGB={0:N2} CommittedGB={1:N2} LimitGB={2:N2}" -f ($os.FreePhysicalMemory/1MB),(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1MB),($os.TotalVirtualMemorySize/1MB)
$kill = @()
$kill += Get-Process GameApp -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 8460,4692,9556 }
$kill += Get-Process QQSpeedMonitor -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 3116,4456,10428 }
$kill += Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue
foreach($p in $kill){ try { "kill pid=$($p.Id) $($p.ProcessName)"; Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { "killfail $($p.Id): $($_.Exception.Message)" } }
Start-Sleep -Seconds 3
$os=Get-CimInstance Win32_OperatingSystem
"after: FreeGB={0:N2} CommittedGB={1:N2}" -f ($os.FreePhysicalMemory/1MB),(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1MB)
"=== remaining ==="
Get-Process GameApp,QQSpeedMonitor,'点这个 别乱点','点我启动服务器 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) $($_.ProcessName) start=$($_.StartTime.ToString('HH:mm:ss'))" }
"=== server config tcpLimit ==="
Select-String -Path 'C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml' -Pattern 'tcpLimit|on:|milliseconds|frequency' -Encoding Default | Select-Object -First 12 | ForEach-Object { $_.Line.Trim() }
"=== firewall Speed rules ==="
(Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | Measure-Object).Count
"=== launch fresh launcher ==="
Remove-Item 'C:\Windows\Temp\archhook.log' -Force -ErrorAction SilentlyContinue
Start-Process -FilePath 'C:\Games\QQSpeed\QQ飞车单机版\点这个 别乱点.exe' -WorkingDirectory 'C:\Games\QQSpeed\QQ飞车单机版'
Start-Sleep -Seconds 8
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeedMonitor|点这个|点我启动' } | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) name=$($_.Name) ws=$([int]($_.WorkingSetSize/1MB))MB start=$($_.CreationDate.ToString('HH:mm:ss'))" }
