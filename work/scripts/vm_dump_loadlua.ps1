$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
$out = $lines | Where-Object { $_ -match 'LoadLuaFile' }
"count=$($out.Count)"
$out | Set-Content -LiteralPath 'C:\Windows\Temp\loadlua_list.txt' -Encoding UTF8
Copy-Item -LiteralPath 'C:\Windows\Temp\loadlua_list.txt' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v58_loadlua_list.txt' -Force
'copied'
