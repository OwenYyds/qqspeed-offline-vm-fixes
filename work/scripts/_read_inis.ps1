$root='C:\Games\QQSpeed\QQ飞车单机版'
foreach($f in @('addconfig.ini','DirSvrInfo1.ini','QQSpeedEntry.ini','client.ini','Releasephysx27_64\addconfig.ini')){
  $p=Join-Path $root $f
  if(Test-Path $p){ "===== $f"; Get-Content $p -Encoding Default | Select-Object -First 40 }
}
"===== archhook.cfg"
Get-Content 'C:\Windows\Temp\archhook.cfg' -Encoding Default
"===== server bin files"
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin' -File | Sort-Object LastWriteTime | ForEach-Object { "$($_.LastWriteTime.ToString('MM-dd HH:mm')) $($_.Length) $($_.Name)" }
