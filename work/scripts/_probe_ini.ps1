$d='C:\Games\QQSpeed\QQ飞车单机版'
foreach($f in 'DirSvrInfo1.ini','DirSvrInfo2.ini','DirSvrInfo3.ini','QQSvrInfo.ini','PeerSvrInfo.ini','WorldDef.ini','vfsconfig.ini','ver.ini','versioninfo.ini'){
  $p=Join-Path $d $f
  if(Test-Path -LiteralPath $p){ '=== '+$f; Get-Content -LiteralPath $p -Encoding Default | Select-Object -First 40 }
}
'=== listen'
Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -ge 10000 -or $_.LocalPort -le 30000 } | Select-Object LocalAddress,LocalPort,OwningProcess | Sort-Object LocalPort | Format-Table -AutoSize | Out-String -Width 120
'=== procs'
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|QQSpeed|offline|点我|Loader|QQSpeedLauncher' } | Select-Object Id,ProcessName,StartTime | Format-Table -AutoSize | Out-String -Width 120
