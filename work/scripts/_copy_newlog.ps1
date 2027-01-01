$src = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -File -Filter '*_dreamland.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output "SRC=$($src.FullName) SIZE=$($src.Length) MTIME=$($src.LastWriteTime)"
Copy-Item -LiteralPath $src.FullName -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_newest_dreamland.log' -Force
$slog = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Copy-Item -LiteralPath $slog.FullName -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live_newest_server_log.txt' -Force
Write-Output "SLOG=$($slog.Name) SIZE=$($slog.Length) MTIME=$($slog.LastWriteTime)"
