$ErrorActionPreference='SilentlyContinue'
Copy-Item 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_v63.log' -Force
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Copy-Item $f.FullName '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_v63.txt' -Force
'copied' | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\copy63_done.txt'
