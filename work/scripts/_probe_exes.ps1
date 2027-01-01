Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Recurse -File -Filter *.exe -Force | ForEach-Object { Write-Output ("EXE {0} {1}" -f $_.Length,$_.FullName) }
Write-Output '--- processes'
Get-Process | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*' } | ForEach-Object { Write-Output ("{0} pid={1} path={2}" -f $_.ProcessName,$_.Id,$_.Path) }
Write-Output "=== done"
