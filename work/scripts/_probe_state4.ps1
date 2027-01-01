$ErrorActionPreference='SilentlyContinue'
Write-Output "=== TIME $(Get-Date -Format 'HH:mm:ss')"
Write-Output "=== PROCS"
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe' OR Name='点这个 别乱点.exe' OR Name='点我启动服务器 别乱点.exe' OR Name='QQSpeedMonitor.exe' OR Name='QQSpeedChatBrowser.exe' OR Name='QQSpeedCefProcess.exe'" | ForEach-Object { "{0} pid={1} start={2} cmd={3}" -f $_.Name,$_.ProcessId,$_.CreationDate,$_.CommandLine }
Write-Output "=== LISTEN"
Get-NetTCPConnection -State Listen | Where-Object {$_.LocalPort -in 27015,27016,3306,27025} | ForEach-Object { "{0}:{1} pid={2}" -f $_.LocalAddress,$_.LocalPort,$_.OwningProcess }
Write-Output "=== CONN to 27015/27016"
Get-NetTCPConnection | Where-Object {$_.LocalPort -in 27015,27016 -or $_.RemotePort -in 27015,27016} | ForEach-Object { "{0} {1}:{2}->{3}:{4} pid={5}" -f $_.State,$_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.OwningProcess }
Write-Output "=== FW Speed rules"
Get-NetFirewallRule | Where-Object {$_.DisplayName -like 'Speed*'} | ForEach-Object { $f=$_ | Get-NetFirewallAddressFilter; $p=$_ | Get-NetFirewallPortFilter; "{0} | {1} | {2} | Enabled={3} | Local={4}:{5} Remote={6}:{7}" -f $_.DisplayName,$_.Direction,$_.Action,$_.Enabled,$f.LocalAddress,$p.LocalPort,$f.RemoteAddress,$p.RemotePort }
Write-Output "=== GAME ROOT version.dll etc"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64' -Force | Where-Object {$_.Name -match 'version|libtcmalloc|myHook|archhook|QQSpeedLauncher'} | ForEach-Object { "{0} {1} {2}" -f $_.Name,$_.Length,$_.LastWriteTime }
Write-Output "=== archhook.cfg"
Get-ChildItem 'C:\Windows\Temp\archhook*' -Force | ForEach-Object { "{0} {1} {2}" -f $_.Name,$_.Length,$_.LastWriteTime }
if (Test-Path 'C:\Windows\Temp\archhook.cfg') { Get-Content 'C:\Windows\Temp\archhook.cfg' -Raw }
Write-Output "=== SERVER LOGS"
$logs = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 2
foreach ($l in $logs) { Write-Output ("--- {0} {1} {2}" -f $l.Name,$l.Length,$l.LastWriteTime); $enc=[System.Text.Encoding]::GetEncoding(936); $fs=[IO.File]::Open($l.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $all=$sr.ReadToEnd(); $sr.Close(); $fs.Close(); $lines=$all -split "`r?`n"; Write-Output ("lines=" + $lines.Count); $lines | Select-Object -Last 30 }
