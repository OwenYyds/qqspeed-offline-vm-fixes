$ErrorActionPreference='Continue'
foreach ($f in @('game_plain.log','archhook.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) {
    try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v152_$f" -Force; "copied $f $((Get-Item $src).Length)" } catch { "copy fail $f : " + $_.Exception.Message }
  } else { "missing $f" }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v152_srvlog.bin' -Force; 'copied srvlog' } catch { 'copy srvlog fail: ' + $_.Exception.Message } }
"done $(Get-Date -Format 'HH:mm:ss')"
