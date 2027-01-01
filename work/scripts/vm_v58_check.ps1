$ErrorActionPreference='Continue'
'--- procs ---'
Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB start=$($_.StartTime.ToString('HH:mm:ss'))" }
'--- archhook hook lines ---'
$ah='C:\Windows\Temp\archhook.log'
if(Test-Path $ah){
  'size=' + (Get-Item $ah).Length
  Select-String -LiteralPath $ah -Pattern 'LuaLoad |LuaBufLoad |LUA-LOAD2CALL|LUA-LOAD2 |LUA-RAW|INJECT ' -Encoding UTF8 | Select-Object -First 40 | ForEach-Object { $_.Line }
}
'--- plain tail ---'
$gp='C:\Windows\Temp\game_plain.log'
if(Test-Path $gp){
  $l=Get-Content -LiteralPath $gp -Encoding UTF8 -Tail 12
  $l | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
}
