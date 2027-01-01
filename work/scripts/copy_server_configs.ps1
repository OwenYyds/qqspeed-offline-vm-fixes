$ErrorActionPreference='Continue'
$b='C:\Games\QQSpeed\服务器\bin'
Copy-Item -LiteralPath (Join-Path $b 'Config\config.yml') -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\server_config.yml' -Force
Copy-Item -LiteralPath (Join-Path $b 'mysql.ini') -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\server_mysql.ini' -Force
"x64 files:"; Get-ChildItem -LiteralPath (Join-Path $b 'x64') -Force | ForEach-Object { "{0} {1}" -f $_.Length,$_.Name }
"bin dll/exe:"; Get-ChildItem -LiteralPath $b -File | Where-Object {$_.Extension -in '.exe','.txt','.ini','.db'} | ForEach-Object { "{0} {1}" -f $_.Length,$_.Name }
