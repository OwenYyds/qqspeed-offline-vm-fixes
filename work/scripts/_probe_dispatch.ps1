$f='C:\Windows\Temp\archhook.log'
Write-Output '--- IFACE DISPATCH (first 400k lines)'
Get-Content $f -TotalCount 400000 | Select-String 'IFACE DISPATCH' | Select-Object -First 20 | ForEach-Object { $_.Line }
Write-Output '--- NET BROADCAST (first 400k lines)'
Get-Content $f -TotalCount 400000 | Select-String 'NET BROADCAST' | Select-Object -First 20 | ForEach-Object { $_.Line }
Write-Output '--- NET TASK (first 400k lines)'
Get-Content $f -TotalCount 400000 | Select-String 'NET TASK' | Select-Object -First 15 | ForEach-Object { $_.Line }
Write-Output '--- IFACE DISPATCH all count in first 400k'
(Get-Content $f -TotalCount 400000 | Select-String 'IFACE DISPATCH').Count
Write-Output '--- NET BROADCAST count in first 400k'
(Get-Content $f -TotalCount 400000 | Select-String 'NET BROADCAST').Count
