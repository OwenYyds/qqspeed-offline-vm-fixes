$d = 'C:\Games\QQSpeed\服务器\bin\Logs'
Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
$lg = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\srv_now.bin' -Force; 'copied ' + $lg.Name }
try { Copy-Item -LiteralPath 'C:\Windows\Temp\s2c_dump.bin' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\s2c_now.bin' -Force; 'copied s2c ' + (Get-Item 'C:\Windows\Temp\s2c_dump.bin').Length } catch { 's2c fail ' + $_.Exception.Message }
try { Copy-Item -LiteralPath 'C:\Windows\Temp\c2s_dump.bin' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\c2s_now.bin' -Force; 'copied c2s ' + (Get-Item 'C:\Windows\Temp\c2s_dump.bin').Length } catch { 'c2s fail ' + $_.Exception.Message }
