$files = @('game_plain.log','archhook.log','render.log')
foreach ($f in $files) {
  try { Copy-Item -LiteralPath "C:\Windows\Temp\$f" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v87_now_$f" -Force; "copied $f" } catch { "fail $f : " + $_.Exception.Message }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v87_now_srvlog.bin' -Force; 'copied srvlog' } catch { 'srv fail ' + $_.Exception.Message } }
