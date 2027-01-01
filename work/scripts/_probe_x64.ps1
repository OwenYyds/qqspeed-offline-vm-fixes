Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\x64' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output '--- Config top'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Config' -Force | Select-Object -First 40 | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output "=== done"
