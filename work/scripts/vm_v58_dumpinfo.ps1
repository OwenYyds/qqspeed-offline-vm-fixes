$ErrorActionPreference='Continue'
'--- lua dump dirs in Temp ---'
Get-ChildItem 'C:\Windows\Temp' -Directory | Where-Object { $_.Name -match 'lua' } | ForEach-Object { $n=(Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum); "$($_.Name) files=$($n.Count) MB=$([math]::Round($n.Sum/1MB,1)) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
$ah='C:\Windows\Temp\archhook.log'
'--- LUA counts ---'
foreach($p in 'LUA-LOAD2CALL','LUA-LOAD2 ','LUA-FILE','LUA-RAW','LUA-BUF','LUA-DEFER','LUA-LOAD '){ "$p = " + (Select-String -LiteralPath $ah -SimpleMatch -Pattern $p -Encoding UTF8 | Measure-Object).Count }
'--- sample LUA-FILE/RAW/BUF lines ---'
Select-String -LiteralPath $ah -Pattern 'LUA-FILE|LUA-RAW|LUA-BUF|LUA-DEFER' -Encoding UTF8 | Select-Object -First 12 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) }
'--- last 10 LUA lines ---'
Select-String -LiteralPath $ah -Pattern 'LUA-' -Encoding UTF8 | Select-Object -Last 10 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) }
