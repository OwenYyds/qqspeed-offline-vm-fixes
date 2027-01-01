$g='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
foreach($n in @('DirSvrInfo1.ini','DirSvrInfo2.ini','DirSvrInfo3.ini','QQSvrInfo.ini','PeerSvrInfo.ini','StunSvrInfo.ini','QQSpeedEntry.ini','monitor.log','stderr.log','BugReportEx.ini','config.json','Tenio.ini')){
  $p=Join-Path $g $n
  if(Test-Path $p){ Write-Output "--- $n"; Get-Content -LiteralPath $p -Encoding Default -ErrorAction SilentlyContinue | Select-Object -First 60 | ForEach-Object { Write-Output $_ } }
}
Write-Output "--- launcher root"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -File -Filter *.ini -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output "=== done"
