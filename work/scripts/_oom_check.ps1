$t=[datetime]'2026-12-27 00:54:00'
Get-WinEvent -FilterHashtable @{LogName='System','Application'; StartTime=$t} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match '内存|memory|Resource-Exhaustion|页面文件|commit|虚拟内存' -or $_.Id -in 2004,2019,2020,1000,1001 } | Sort-Object TimeCreated | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) [$($_.LogName)] id=$($_.Id) $($_.ProviderName): $($_.Message.Substring(0,[Math]::Min(300,$_.Message.Length)))" }
"=== pagefile ==="
Get-CimInstance Win32_PageFileUsage | ForEach-Object { "$($_.Name) AllocMB=$($_.AllocatedBaseSize) CurMB=$($_.CurrentUsage) PeakMB=$($_.PeakUsage)" }
Get-CimInstance Win32_ComputerSystem | ForEach-Object { "AutoPageFile=$($_.AutomaticManagedPagefile)" }
"=== uptime ==="
(Get-CimInstance Win32_OperatingSystem).LastBootUpTime
