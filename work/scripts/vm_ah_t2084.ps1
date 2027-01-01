$ah='C:\Windows\Temp\archhook.log'
'--- lines mentioning 2084 (last 20) ---'
Select-String -LiteralPath $ah -Pattern '^\[2084\]' -Encoding UTF8 | Select-Object -Last 20 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) }
'--- last 5 lines overall ---'
Get-Content -LiteralPath $ah -Encoding UTF8 -Tail 5 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
'--- count of IAT patched lines ---'
(Select-String -LiteralPath $ah -Pattern 'IAT patched' -Encoding UTF8 | Measure-Object).Count
'--- thread ids seen in last 200 lines ---'
Get-Content -LiteralPath $ah -Encoding UTF8 -Tail 200 | ForEach-Object { if($_ -match '^\[(\d+)\]'){ $Matches[1] } } | Group-Object | ForEach-Object { "$($_.Name) x$($_.Count)" }
