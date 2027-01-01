$s='C:\Games\QQSpeed\服务器\所需替换的数据库'; $d='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
Copy-Item -LiteralPath (Join-Path $s 'user.sql') -Destination (Join-Path $d 'offline_user.sql') -Force
Copy-Item -LiteralPath (Join-Path $s 'player.sql') -Destination (Join-Path $d 'offline_player.sql') -Force
'sql copied'
