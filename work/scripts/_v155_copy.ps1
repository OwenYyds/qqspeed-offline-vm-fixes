$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) {
    try { Copy-Item -LiteralPath $src -Destination "$dst\v155race_$f" -Force; "copied $f $((Get-Item $src).Length)" } catch { "copy fail $f : " + $_.Exception.Message }
  }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "newest srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; Copy-Item -LiteralPath $lg.FullName -Destination "$dst\v155race_srvlog.bin" -Force; 'copied srvlog' }
