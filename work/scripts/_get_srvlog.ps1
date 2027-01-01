$src='C:\Games\QQSpeed\服务器\bin\Logs\20261227004508_log.txt'
$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_004508_full.txt'
Copy-Item -LiteralPath $src -Destination $dst -Force
(Get-Item $dst).Length
