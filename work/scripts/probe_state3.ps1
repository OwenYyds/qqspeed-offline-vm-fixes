$ErrorActionPreference='Continue'
Write-Output ("NOW " + (Get-Date -Format 'HH:mm:ss'))
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|QQSpeed|offline_server|服务器|点我|tcpproxy|SpeedMonitor|Chat' } | Select-Object Id,ProcessName,MainWindowTitle,StartTime,Responding | Format-Table -AutoSize | Out-String -Width 200 | Write-Output
$srv = Get-Process | Where-Object { $_.ProcessName -match 'offline_server|服务器|点我' }
if ($srv) {
  $dir = Split-Path $srv[0].Path -Parent
  Write-Output ("SERVER PATH " + $srv[0].Path)
  $log = Get-ChildItem (Join-Path $dir 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  Write-Output ("LOG " + $log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime.ToString('HH:mm:ss'))
  Write-Output '--- log tail ---'
  Get-Content $log.FullName -Tail 25 -Encoding Default | Write-Output
}
Write-Output '--- 27015/27016 conns ---'
Get-NetTCPConnection -State Established,TimeWait -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016,27025 } | Group-Object LocalPort,State | Select-Object Count,Name | Format-Table -AutoSize | Out-String | Write-Output
Write-Output '--- firewall Speed rules ---'
(Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | Measure-Object).Count
