$d='C:\Games\QQSpeed\服务器\bin\Logs'
Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime -Descending | Select-Object -First 12 | ForEach-Object { Write-Output ("{0}  {1}  {2}" -f $_.Name,$_.Length,$_.LastWriteTime.ToString('HH:mm:ss')) }
Write-Output ("now=" + (Get-Date).ToString('HH:mm:ss'))
