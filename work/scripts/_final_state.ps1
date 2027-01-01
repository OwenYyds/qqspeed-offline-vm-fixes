$os=Get-CimInstance Win32_OperatingSystem
"FreeGB={0:N2} CommittedGB={1:N2}" -f ($os.FreePhysicalMemory/1MB),(($os.TotalVirtualMemorySize-$os.FreeVirtualMemory)/1MB)
Get-Process GameApp,QQSpeedMonitor,'点这个 别乱点','点我启动服务器 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) name=$($_.ProcessName) ws=$([int]($_.WorkingSet64/1MB))MB title=$($_.MainWindowTitle)" }
"firewall Speed rules=" + (Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | Measure-Object).Count
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 1
"log=$($f.Name) size=$($f.Length) mtime=$($f.LastWriteTime.ToString('HH:mm:ss'))"
$p='C:\Windows\Temp\game_plain.log'; $fi=Get-Item $p; "plain size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss'))"
