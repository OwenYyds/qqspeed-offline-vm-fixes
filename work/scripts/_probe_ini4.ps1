$g='C:\Games\QQSpeed\QQ飞车单机版'
$r=Join-Path $g 'Releasephysx27_64'
foreach($p in @((Join-Path $r 'QQSpeedEntry.ini'),(Join-Path $r 'stderr.log'),(Join-Path $g 'monitor.log'),(Join-Path $g 'version.ini'),(Join-Path $g 'DirSvrInfo1.ini'))){
  if(Test-Path $p){ Write-Output "--- $p"; Get-Content -LiteralPath $p -Encoding Default -ErrorAction SilentlyContinue | Select-Object -First 80 | ForEach-Object { Write-Output $_ } }
}
Write-Output "--- recent files (game dir top, modified today)"
Get-ChildItem -LiteralPath $g -File -Force | Where-Object {$_.LastWriteTime -gt (Get-Date).AddHours(-3)} | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Get-ChildItem -LiteralPath $r -File -Force | Where-Object {$_.LastWriteTime -gt (Get-Date).AddHours(-3)} | ForEach-Object { Write-Output ("R {0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output "--- NetLog head/tail"
$n='C:\Mac\Home\Documents\QQ飞车\10105\日志\NetLog.txt'
if(Test-Path $n){ Write-Output ("len="+(Get-Item $n).Length); Get-Content -LiteralPath $n -Encoding Default | Select-Object -First 40 | ForEach-Object { Write-Output $_ }; Write-Output '...'; Get-Content -LiteralPath $n -Encoding Default | Select-Object -Last 40 | ForEach-Object { Write-Output $_ } }
Write-Output "=== done"
