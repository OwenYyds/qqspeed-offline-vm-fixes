$l='C:\Games\QQSpeed\服务器\bin\Logs'
Get-ChildItem -LiteralPath $l -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 15 | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.LastWriteTime,$_.Length,$_.Name) }
Write-Output '--- access_log tail'
$p='C:\Games\QQSpeed\服务器\bin\access_log.txt'
if(Test-Path -LiteralPath $p){ Get-Content -LiteralPath $p -Tail 40 -Encoding Default }
else { Write-Output 'no access_log.txt' }
Write-Output "=== done"
