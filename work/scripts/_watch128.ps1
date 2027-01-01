$ErrorActionPreference='Continue'
$out = '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v128_live_watch'
if (-not (Test-Path $out)) { New-Item -ItemType Directory -Path $out -Force | Out-Null }
$t0 = Get-Date
for ($i=0; $i -lt 140; $i++) {
  $gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  $srv = Get-Process | Where-Object { $_.ProcessName -like '点我启动服务器*' } | Select-Object -First 1
  $g = if ($gp) { "pid=$($gp.Id) ws=$([int]($gp.WorkingSet64/1MB))MB" } else { "GONE" }
  $s = if ($srv) { "pid=$($srv.Id)" } else { "GONE" }
  $st = "t=$([int]((Get-Date)-$t0).TotalSeconds)s gameapp=$g srv=$s time=$(Get-Date -Format 'HH:mm:ss')"
  try { Set-Content -LiteralPath (Join-Path $out 'status.txt') -Value $st -Encoding UTF8 } catch {}
  foreach ($f in @('game_plain.log','s2c_dump.bin','c2s_dump.bin')) {
    $src = "C:\Windows\Temp\$f"
    if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination (Join-Path $out $f) -Force } catch {} }
  }
  if (($i % 3) -eq 0) {
    $src = 'C:\Windows\Temp\archhook.log'
    if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination (Join-Path $out 'archhook.log') -Force } catch {} }
  }
  $lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($lg) { try { Copy-Item -LiteralPath $lg.FullName -Destination (Join-Path $out 'srvlog.bin') -Force } catch {} }
  if (-not $gp) { if ($i -ge 1) { break } }
  Start-Sleep -Seconds 10
}
"watch done $(Get-Date -Format 'HH:mm:ss')"
