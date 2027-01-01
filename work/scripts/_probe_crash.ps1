$ErrorActionPreference='Continue'
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("proc " + $_.Name + " pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB title=[" + $_.MainWindowTitle + "]") }
Write-Output "=== event 1000 (last 8) ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 8 -ErrorAction SilentlyContinue | ForEach-Object { $m=$_.Message -replace "`r`n"," | "; Write-Output ($_.TimeCreated.ToString('MM-dd HH:mm:ss') + " :: " + $m.Substring(0,[Math]::Min(420,$m.Length))) }
Write-Output "=== event 1001 (last 3) ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1001} -MaxEvents 3 -ErrorAction SilentlyContinue | ForEach-Object { $m=$_.Message -replace "`r`n"," | "; Write-Output ($_.TimeCreated.ToString('MM-dd HH:mm:ss') + " :: " + $m.Substring(0,[Math]::Min(300,$m.Length))) }
Write-Output "=== dumps ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\dumps' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { Write-Output ($_.Name + " " + $_.Length + " " + $_.LastWriteTime) }
Write-Output "=== dll hash ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64' -Filter '*.dll' | Where-Object { $_.Name -match 'tcmalloc|archhook' } | ForEach-Object { Write-Output ($_.Name + " " + $_.Length + " " + $_.LastWriteTime + " " + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash) }
