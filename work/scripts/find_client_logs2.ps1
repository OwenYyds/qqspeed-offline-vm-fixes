$ErrorActionPreference='Continue'
$since = Get-Date '2026-12-26 21:30:00'
$roots = @('C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64')
foreach ($r in $roots) {
  Get-ChildItem $r -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $since -and $_.Extension -in '.log','.txt','.lua','.luc' } | Sort-Object LastWriteTime -Descending | Select-Object -First 25 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 250 | Write-Output
}
Write-Output '--- user dirs ---'
Get-ChildItem $env:USERPROFILE -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name | Write-Output
