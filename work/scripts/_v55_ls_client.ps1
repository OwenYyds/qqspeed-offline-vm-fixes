$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-ChildItem $rd -File -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 40 Name,Length | Format-Table -AutoSize | Out-String -Width 200
'--- dirs ---'
Get-ChildItem $rd -Directory -ErrorAction SilentlyContinue | Select-Object -First 20 Name | Format-Table -AutoSize | Out-String
