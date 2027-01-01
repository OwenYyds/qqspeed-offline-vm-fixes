$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$root='C:\Games\QQSpeed\服务器'
"root=$root"
Get-ChildItem -LiteralPath $root -Force | ForEach-Object { "{0} {1} {2}" -f $_.Mode,$_.LastWriteTime.ToString('MM-dd HH:mm:ss'),$_.Name }
"--- recent files ---"
Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddHours(-2) -and $_.Length -lt 100MB } | Sort-Object LastWriteTime -Descending | Select-Object -First 50 | ForEach-Object { "{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'),$_.Length,$_.FullName }
