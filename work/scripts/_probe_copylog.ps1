$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs\12_26_21_32_31_7772_dreamland.log' -Destination "$dst\dreamland_7772.log" -Force
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs\TAQQLOG.txt' -Destination "$dst\TAQQLOG.txt" -Force
Copy-Item -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs\QQDownloadAssistant.log' -Destination "$dst\QQDownloadAssistant.log" -Force
Get-ChildItem -LiteralPath $dst -Filter 'dreamland_7772.log' | ForEach-Object { Write-Output ("copied " + $_.Length) }
