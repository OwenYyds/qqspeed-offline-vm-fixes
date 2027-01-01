$p='C:\Games\QQSpeed\服务器\bin\Logs\20261226210845_log.txt'
$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\server_latest_log.txt'
Copy-Item -LiteralPath $p -Destination $dst -Force
$t=Get-Content -LiteralPath $p -Encoding Default
$t | Select-Object -Last 60 | ForEach-Object { Write-Output $_ }
Write-Output "=== done"
