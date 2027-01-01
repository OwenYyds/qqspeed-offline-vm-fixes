$ErrorActionPreference='Continue'
'--- agent_out ---'
if(Test-Path 'C:\Windows\Temp\agent_out.txt'){ Get-Content 'C:\Windows\Temp\agent_out.txt' -Encoding UTF8 -Tail 15 }
'--- procs ---'
Get-Process GameApp,QQSpeedMonitor,consent -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]" }
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe'" | ForEach-Object { "cmd=$($_.CommandLine)" }
'--- plain tail ---'
Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 -Tail 14 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
'--- lines ---'
(Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 | Measure-Object -Line).Lines
