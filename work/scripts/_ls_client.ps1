$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-ChildItem -LiteralPath $root | Select-Object Name,Length,Mode | Format-Table -AutoSize | Out-String -Width 200
'--- res:'
Get-ChildItem -LiteralPath "$root\res" | Select-Object Name,Length,Mode | Format-Table -AutoSize | Out-String -Width 200
