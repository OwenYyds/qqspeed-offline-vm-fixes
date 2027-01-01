$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$p = Join-Path $rd 'Data\Avatar\kart_new\12720'
if (Test-Path $p) { Get-ChildItem -Recurse $p | Select-Object -First 60 | ForEach-Object { $_.FullName.Substring($rd.Length) + ' ' + $_.Length } } else { "NOT FOUND: $p" }
'--- 10020'
$p2 = Join-Path $rd 'Data\Avatar\kart_new\10020'
if (Test-Path $p2) { (Get-ChildItem -Recurse $p2 | Measure-Object).Count } else { "NOT FOUND: $p2" }
'--- kart_new dirs count'
(Get-ChildItem (Join-Path $rd 'Data\Avatar\kart_new') -Directory | Measure-Object).Count
