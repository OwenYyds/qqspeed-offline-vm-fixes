$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$root='C:\Games\QQSpeed\服务器'
Get-ChildItem -LiteralPath $root -Directory -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 120 | ForEach-Object { $_.FullName.Substring($root.Length) }
"--- bin files ---"
Get-ChildItem -LiteralPath (Join-Path $root 'bin') -Force | Sort-Object Name | ForEach-Object { "{0} {1} {2}" -f $_.Mode,$_.Length,$_.Name }
