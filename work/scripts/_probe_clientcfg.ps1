$g='C:\Games\QQSpeed\QQ飞车单机版'
foreach($f in @('DirSvrInfo1.ini','DirSvrInfo2.ini','DirSvrInfo3.ini','QQSvrInfo.ini','version.ini','QQSpeedEntry.ini','stderr.log','monitor.log')){
  $p=Join-Path $g $f
  if(Test-Path -LiteralPath $p){ Write-Output ("=== $f ("+(Get-Item -LiteralPath $p).Length+")"); Get-Content -LiteralPath $p -Encoding Default -TotalCount 40 }
}
Write-Output "=== done"
