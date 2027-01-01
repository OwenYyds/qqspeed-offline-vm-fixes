$g='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Write-Output "=== root files"
Get-ChildItem -LiteralPath $g -File | Where-Object { $_.Extension -in '.ini','.cfg','.txt','.xml','.json','.yml' } | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
foreach($n in @('QQSpeedEntry.ini','client.ini','config.ini','QQSpeed.ini','speed.ini','setting.ini','user.ini')){
  $p=Join-Path $g $n
  if(Test-Path $p){ Write-Output "--- $n"; Get-Content -LiteralPath $p -Encoding Default | ForEach-Object { Write-Output $_ } }
}
Write-Output "=== search strings in small configs (game root + server Config)"
$pat='61\.241|10159|dxdir|27015|127\.0\.0\.1'
Get-ChildItem -LiteralPath $g -File -Include *.ini,*.cfg,*.txt,*.xml -ErrorAction SilentlyContinue | ForEach-Object { $m=Select-String -LiteralPath $_.FullName -Pattern $pat -ErrorAction SilentlyContinue; if($m){ Write-Output ("HIT " + $_.Name); $m | Select-Object -First 5 | ForEach-Object { Write-Output ("   " + $_.Line.Substring(0,[Math]::Min(200,$_.Line.Length))) } } }
$c='C:\Games\QQSpeed\服务器\bin\Config'
if(Test-Path $c){ Get-ChildItem -LiteralPath $c -File | ForEach-Object { $m=Select-String -LiteralPath $_.FullName -Pattern '61\.241|10159|dxdir' -ErrorAction SilentlyContinue; if($m){ Write-Output ("HIT " + $_.Name); $m | Select-Object -First 3 | ForEach-Object { Write-Output ("   " + $_.Line.Substring(0,[Math]::Min(200,$_.Line.Length))) } } } }
Write-Output "=== launcher dir files"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -Force | ForEach-Object { Write-Output ("{0} {1} {2}" -f $_.Length,$_.LastWriteTime,$_.Name) }
Write-Output "=== done"
