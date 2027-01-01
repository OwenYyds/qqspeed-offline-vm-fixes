Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output '--- Config dir count'
(Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Recurse -File -Force | Measure-Object).Count
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Directory -Force | ForEach-Object { $c=(Get-ChildItem -LiteralPath $_.FullName -Recurse -File -Force | Measure-Object -Sum Length); Write-Output ("DIR {0} files={1} bytes={2}" -f $_.Name,$c.Count,$c.Sum) }
Write-Output "=== done"
