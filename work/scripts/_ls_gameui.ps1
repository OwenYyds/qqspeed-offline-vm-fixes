$root='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$r="$root\Res\uires"
"uires exists: " + (Test-Path $r)
if (Test-Path $r) { Get-ChildItem $r -Directory | Select-Object -First 40 -ExpandProperty Name }
"--- gameui*.lua* ---"
Get-ChildItem $root -Recurse -Include 'gameui*.lua','gameui*.luc' -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { $_.FullName + ' ' + $_.Length }
