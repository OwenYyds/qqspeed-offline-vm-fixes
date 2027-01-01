$root='C:\Games\QQSpeed'
'--- .lua files ---'
Get-ChildItem -LiteralPath $root -Recurse -File -Include *.lua -ErrorAction SilentlyContinue | Select-Object -First 40 | ForEach-Object { "{0} {1}" -f $_.Length,$_.FullName }
'--- .vfs / .pak dirs ---'
Get-ChildItem -LiteralPath $root -Recurse -File -Include *.vfs,*.pak -ErrorAction SilentlyContinue | Group-Object DirectoryName | ForEach-Object { "{0} count={1} mb={2}" -f $_.Name,$_.Count,[math]::Round(($_.Group | Measure-Object Length -Sum).Sum/1MB,1) }
'--- dirs with res in name ---'
Get-ChildItem -LiteralPath $root -Recurse -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'res|vfs|data|script' } | Select-Object -First 30 | ForEach-Object { $_.FullName }
