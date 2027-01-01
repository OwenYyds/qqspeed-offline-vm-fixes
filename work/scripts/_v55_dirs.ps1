$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-ChildItem $rd -Directory -ErrorAction SilentlyContinue | ForEach-Object { $sz=(Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum; "{0,-28} {1,12:N0}" -f $_.Name,$sz }
'--- big files ---'
Get-ChildItem $rd -File -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 25 | ForEach-Object { "{0,-40} {1,12:N0}" -f $_.Name,$_.Length }
