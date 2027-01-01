Write-Output "=== mysql.ini"
Get-Content -LiteralPath 'C:\Games\QQSpeed\服务器\bin\mysql.ini' -Raw -Encoding Default
Write-Output "=== services"
Get-Service | Where-Object { $_.Name -match 'mysql|maria' -or $_.DisplayName -match 'mysql|maria' } | ForEach-Object { Write-Output ($_.Name + " | " + $_.Status + " | " + $_.DisplayName) }
Write-Output "=== listening 3306"
Get-NetTCPConnection -State Listen -LocalPort 3306 -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ($_.LocalAddress + ":" + $_.LocalPort + " pid=" + $_.OwningProcess) }
Write-Output "=== Config dir"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Config' -Force -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ($_.Length.ToString() + " " + $_.Name) }
