$root='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -match '^(res|Res|data|Data)' -or $_.Extension -in '.vfs','.dat','.pak','.res' } | Select-Object Name,Length,PSIsContainer | Format-Table | Out-String
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -Force | Select-Object Name,Length,PSIsContainer | Format-Table | Out-String
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -File -Filter 'mapsel.luc' -ErrorAction SilentlyContinue | Select-Object -First 5 FullName,Length | Format-Table | Out-String
