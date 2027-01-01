Write-Output "=== server process ==="
Get-CimInstance Win32_Process -Filter "Name like '%点我启动服务器%'" | Select-Object ProcessId,ParentProcessId,CreationDate,ExecutablePath,CommandLine | Format-List | Out-String | Write-Output
Write-Output "=== all listening 27015/27016 ==="
Get-NetTCPConnection -State Listen -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table | Out-String | Write-Output
Write-Output "=== firewall Speed rules ==="
Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | ForEach-Object { $f=$_ | Get-NetFirewallAddressFilter; $p=$_ | Get-NetFirewallPortFilter; "$($_.DisplayName) | $($_.Action) | $($_.Direction) | local=$($p.LocalPort) | remote=$($f.RemoteAddress)" } | Out-String | Write-Output
Write-Output "=== server exe files ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -File | Where-Object { $_.Name -match '点我|offline|\.orig|\.bak' } | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== ASpeedConfig.yml tcpLimit ==="
Get-Content -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml' -Encoding Default | Select-String -Pattern 'tcpLimit|on:|milliseconds|frequency|IpBan|LoginMode' | Out-String | Write-Output
Write-Output "=== exe hash ==="
Get-FileHash -LiteralPath 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe' -Algorithm SHA256 | Select-Object Hash,Path | Format-List | Out-String | Write-Output
Write-Output "=== recent server logs ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 4 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== GameApp processes ==="
Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object Id,StartTime,WorkingSet64,MainWindowTitle | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== connections to 27015 ==="
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | Select-Object State,LocalAddress,LocalPort,RemoteAddress,RemotePort,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
