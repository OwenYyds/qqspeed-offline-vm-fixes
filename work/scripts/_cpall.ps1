$ErrorActionPreference='SilentlyContinue'
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\'
Copy-Item C:\Windows\Temp\game_plain.log ($dst+'m173_game_plain.log') -Force
Copy-Item C:\Windows\Temp\archhook.log ($dst+'m173_archhook.log') -Force
Copy-Item C:\Windows\Temp\dbg.log ($dst+'m173_dbg.log') -Force
Copy-Item C:\Windows\Temp\render.log ($dst+'m173_render.log') -Force
Copy-Item C:\Windows\Temp\snap.log ($dst+'m173_snap.log') -Force
if (Test-Path C:\Windows\Temp\s2c_dump.bin) { Copy-Item C:\Windows\Temp\s2c_dump.bin ($dst+'m173_s2c_dump.bin') -Force }
if (Test-Path C:\Windows\Temp\c2s_dump.bin) { Copy-Item C:\Windows\Temp\c2s_dump.bin ($dst+'m173_c2s_dump.bin') -Force }
$d=Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' -Filter *.txt | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest srvlog: $($d.Name) $($d.Length)"
Copy-Item $d.FullName ($dst+'m173_srvlog.txt') -Force
Get-ChildItem $dst -Filter 'm173_*' | ForEach-Object { "$($_.Name) $($_.Length)" }
