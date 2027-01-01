$b='C:\Games\QQSpeed\服务器\bin'; $dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
Copy-Item -LiteralPath (Join-Path $b '点我启动服务器 别乱点.exe') -Destination (Join-Path $dst 'offline_server.exe') -Force
Copy-Item -LiteralPath (Join-Path $b 'User.db') -Destination (Join-Path $dst 'offline_User.db') -Force
Copy-Item -LiteralPath (Join-Path $b 'license.dat') -Destination (Join-Path $dst 'offline_license.dat') -Force
'copied'
