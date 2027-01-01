$root='C:\Games\QQSpeed'
$all=Get-ChildItem -LiteralPath $root -Recurse -File -ErrorAction SilentlyContinue
"total_files=$($all.Count) total_mb=$([math]::Round(($all | Measure-Object Length -Sum).Sum/1MB,1))"
$all | Group-Object { $_.Extension.ToLower() } | Sort-Object Count -Descending | Select-Object -First 25 | ForEach-Object { "{0} {1}" -f $_.Name,$_.Count }
'--- top-level dirs ---'
Get-ChildItem -LiteralPath $root -Directory | ForEach-Object { $_.FullName }
'--- client dir files >1MB ---'
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64' -File -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 25 | ForEach-Object { "{0} {1}" -f $_.Length,$_.Name }
