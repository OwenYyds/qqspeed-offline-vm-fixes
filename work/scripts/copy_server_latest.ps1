$src='C:\Games\QQSpeed\服务器\bin\Logs'
Get-ChildItem -LiteralPath $src -File | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { "{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'),$_.Length,$_.Name }
$f=Get-ChildItem -LiteralPath $src -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($f){ Copy-Item -LiteralPath $f.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\server_latest.log' -Force; 'copied '+$f.Name }
