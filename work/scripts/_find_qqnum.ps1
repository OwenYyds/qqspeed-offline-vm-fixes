[Console]::OutputEncoding=[Text.Encoding]::UTF8
'--- registry search ---'
$r = reg query HKCU\Software /f 1223566602 /s /d 2>$null | Select-String -Pattern '1223566602' | Select-Object -First 12
$r | ForEach-Object { '  ' + $_.ToString() }
'--- registry search (nick) ---'
reg query HKCU\Software /f "嗨丶你的老狗" /s /d 2>$null | Select-String -Pattern '嗨' | Select-Object -First 5 | ForEach-Object { '  ' + $_.ToString() }
'--- files under QQSpeed root (config text) ---'
$root='C:\Games\QQSpeed\QQ飞车单机版'
Get-ChildItem -LiteralPath $root -Recurse -File -Include *.ini,*.cfg,*.conf,*.txt,*.xml,*.json,*.dat -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 2000000 } | Select-Object -First 4000 | ForEach-Object {
  try { $t = [IO.File]::ReadAllText($_.FullName) ; if ($t -match '1223566602') { '  HIT ' + $_.FullName } } catch {}
}
'--- server dir root files ---'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Directory | ForEach-Object { '  ' + $_.FullName }
'--- where User.db ---'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -File -Include *.db,*.sqlite -ErrorAction SilentlyContinue | ForEach-Object { '  ' + $_.FullName + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('MM-dd HH:mm') }
'done'
