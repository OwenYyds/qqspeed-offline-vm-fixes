$ah='C:\Windows\Temp\archhook.log'
'size=' + (Get-Item $ah).Length
Get-Content -LiteralPath $ah -Encoding UTF8 -Tail 25 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
'--- last LUA lines ---'
Select-String -LiteralPath $ah -Pattern 'LUA-' -Encoding UTF8 | Select-Object -Last 8 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) }
