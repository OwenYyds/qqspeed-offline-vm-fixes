$b='C:\Games\QQSpeed\服务器\bin'
Get-ChildItem -LiteralPath $b -Force | Select-Object Mode,Length,LastWriteTime,Name | Format-Table -AutoSize | Out-String -Width 200
'--- Config'
Get-ChildItem -LiteralPath (Join-Path $b 'Config') -Force -Recurse | Select-Object Length,LastWriteTime,FullName | Format-Table -AutoSize | Out-String -Width 220
'--- data-ish dirs'
Get-ChildItem -LiteralPath $b -Directory -Force | ForEach-Object { $_.FullName + ' : ' + (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue | Measure-Object).Count }
