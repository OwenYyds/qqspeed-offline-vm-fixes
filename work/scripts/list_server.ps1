$root='C:\Games\QQSpeed\服务器'
Get-ChildItem -LiteralPath $root -Directory | ForEach-Object { "DIR $($_.FullName)" }
Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.exe','.dll','.lua','.luc','.ini','.txt' -and $_.Length -lt 50MB } | Sort-Object Length -Descending | Select-Object -First 40 FullName,Length | Format-Table -AutoSize | Out-String
