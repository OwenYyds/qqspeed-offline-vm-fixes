$g='C:\Games\QQSpeed\QQ飞车单机版'
foreach($n in @('DirSvrInfo1.ini','DirSvrInfo2.ini','DirSvrInfo3.ini','QQSvrInfo.ini','PeerSvrInfo.ini','StunSvrInfo.ini','QQSpeedEntry.ini','monitor.log','version.ini','versioninfo.ini')){
  $p=Join-Path $g $n
  if(Test-Path $p){ Write-Output "--- $n"; Get-Content -LiteralPath $p -Encoding Default -ErrorAction SilentlyContinue | Select-Object -First 80 | ForEach-Object { Write-Output $_ } }
}
$p=Join-Path $g 'Releasephysx27_64\QQSpeedEntry.ini'; if(Test-Path $p){ Write-Output '--- R64 QQSpeedEntry.ini'; Get-Content -LiteralPath $p -Encoding Default | ForEach-Object { Write-Output $_ } }
$p=Join-Path $g 'Releasephysx27_64\stderr.log'; if(Test-Path $p){ Write-Output '--- R64 stderr.log'; Get-Content -LiteralPath $p -Encoding Default | ForEach-Object { Write-Output $_ } }
Write-Output "=== done"
