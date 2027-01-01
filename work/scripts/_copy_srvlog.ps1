$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Copy-Item -LiteralPath $log.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_latest.txt' -Force
Write-Output ("copied " + $log.Name + " size=" + $log.Length)
