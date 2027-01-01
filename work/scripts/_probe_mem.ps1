$ErrorActionPreference='Continue'
$os=Get-CimInstance Win32_OperatingSystem
Write-Output ("TotalVisibleMemorySize=" + [int]($os.TotalVisibleMemorySize/1KB) + "MB FreePhysical=" + [int]($os.FreePhysicalMemory/1KB) + "MB TotalVirtual=" + [int]($os.TotalVirtualMemorySize/1KB) + "MB FreeVirtual=" + [int]($os.FreeVirtualMemory/1KB) + "MB")
Write-Output "=== top procs by ws ==="
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 12 | ForEach-Object { Write-Output ($_.Name + " pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB pm=" + [int]($_.PrivateMemorySize64/1MB) + "MB") }
Write-Output "=== pagefile ==="
Get-CimInstance Win32_PageFileUsage | ForEach-Object { Write-Output ($_.Name + " Allocated=" + $_.AllocatedBaseSize + "MB CurrentUsage=" + $_.CurrentUsage + "MB Peak=" + $_.PeakUsage) }
Write-Output "=== who is logged / sessions ==="
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe' or Name='QQSpeedMonitor.exe' or Name='点这个 别乱点.exe'" | ForEach-Object { Write-Output ($_.Name + " pid=" + $_.ProcessId + " started=" + $_.CreationDate) }
