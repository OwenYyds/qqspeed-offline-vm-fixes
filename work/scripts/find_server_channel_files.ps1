$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)channel|server|room|频道|服务器|房间' -and $_.Length -lt 20MB } | Select-Object -First 100 | ForEach-Object { "{0} {1}" -f $_.Length,$_.FullName }
