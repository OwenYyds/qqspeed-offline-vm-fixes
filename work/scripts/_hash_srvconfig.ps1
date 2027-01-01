$d='C:\Games\QQSpeed\服务器\bin\Config'
Get-ChildItem -LiteralPath $d -File | ForEach-Object { "{0}`t{1}`t{2}" -f $_.Name,$_.Length,(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash } | Set-Content -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_server_config.sha' -Encoding UTF8
'saved'
