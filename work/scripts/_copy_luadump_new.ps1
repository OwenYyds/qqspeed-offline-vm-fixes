$src = 'C:\Users\owen\Desktop\lua_dump'
$dst = 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_live'
if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Path $dst | Out-Null }
$all = Get-ChildItem -LiteralPath $src -File
$sel = $all | Where-Object { $_.LastWriteTime -gt [datetime]'2026-12-26 21:30:00' -or $_.Name -match 'roomsel|Room|createroom|Mediator' }
Write-Output "total=$($all.Count) selected=$($sel.Count)"
$n=0
foreach ($f in $sel) {
  Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $dst $f.Name) -Force -ErrorAction SilentlyContinue
  $n++
}
Write-Output "copied=$n"
