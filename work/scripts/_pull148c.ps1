$ev='\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps'
foreach($p in @(@('C:\Windows\Temp\game_plain.log','a148_gp.log'),@('C:\Windows\Temp\archhook.log','a148_ah.log'),@('C:\Windows\Temp\s2c_dump.bin','a148_s2c.bin'),@('C:\Windows\Temp\c2s_dump.bin','a148_c2s.bin'))){
  try { Copy-Item -LiteralPath $p[0] -Destination (Join-Path $ev $p[1]) -Force; "copied $($p[1]) " + (Get-Item $p[0]).Length } catch { "fail $($p[0]) " + $_.Exception.Message }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($lg){ "srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; Copy-Item -LiteralPath $lg.FullName -Destination (Join-Path $ev 'a148_srv.bin') -Force }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" }
Get-Date -Format 'HH:mm:ss'
