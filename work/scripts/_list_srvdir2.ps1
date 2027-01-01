$b='C:\Games\QQSpeed\服务器\bin'
Get-ChildItem -LiteralPath $b -Force | Where-Object { $_.PSIsContainer -eq $false } | Select-Object Length,LastWriteTime,Name | Format-Table -AutoSize | Out-String -Width 200
'--- file'
Get-ChildItem -LiteralPath (Join-Path $b 'file') -Force -Recurse | Select-Object Length,Name | Format-Table -AutoSize | Out-String -Width 200
'--- x64/Advanced/Bot'
foreach($d in 'x64','Advanced','Bot','Map'){ '['+$d+']'; Get-ChildItem -LiteralPath (Join-Path $b $d) -Force | Select-Object Length,Name | Format-Table -AutoSize | Out-String -Width 200 }
