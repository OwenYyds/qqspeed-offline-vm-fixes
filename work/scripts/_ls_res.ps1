$ErrorActionPreference='SilentlyContinue'
$p='C:\Games\QQSpeed\QQ飞车单机版'
Get-ChildItem -LiteralPath $p | Select-Object Name,Mode | Format-Table -AutoSize | Out-String -Width 200
'--- find res dirs:'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -Depth 4 -Directory -Filter 'res' | Select-Object FullName | Format-Table -AutoSize | Out-String -Width 250
'--- netMsgs:'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -Depth 5 -Directory -Filter 'netMsgs' | Select-Object FullName | Format-Table -AutoSize | Out-String -Width 250
