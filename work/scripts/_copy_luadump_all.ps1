$src = 'C:\Users\owen\Desktop\lua_dump'
$dst = 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_live'
if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Path $dst | Out-Null }
$all = Get-ChildItem -LiteralPath $src -File
$n=0
foreach ($f in $all) {
  $t = Join-Path $dst $f.Name
  if (-not (Test-Path -LiteralPath $t)) {
    Copy-Item -LiteralPath $f.FullName -Destination $t -Force -ErrorAction SilentlyContinue
    $n++
  }
}
Write-Output "total=$($all.Count) copied_new=$n"
