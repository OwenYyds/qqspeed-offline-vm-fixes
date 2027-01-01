netstat -ano | Select-String 'ESTABLISHED' | Select-String ':27015|:27016'
Write-Output '--- recent server log tail'
$l='C:\Games\QQSpeed\服务器\bin\Logs'
$f=Get-ChildItem -LiteralPath $l -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Get-Content -LiteralPath $f.FullName -Encoding Default -Tail 15 | ForEach-Object { Write-Output $_ }
Write-Output "=== done"
