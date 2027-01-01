$ErrorActionPreference='Continue'
'--- procs ---'
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|powershell|QQDownload|cmd.exe|consent' } | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) name=$($_.Name) ws=$([int]($_.WorkingSetSize/1MB))MB start=$($_.CreationDate) cmd=$($_.CommandLine)" }
'--- agent files ---'
Get-ChildItem 'C:\Windows\Temp\agent_*.txt' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
'--- plain lines/tail ---'
$gp='C:\Windows\Temp\game_plain.log'
if(Test-Path $gp){
  'lines=' + (Get-Content -LiteralPath $gp -Encoding UTF8 | Measure-Object -Line).Lines
  Get-Content -LiteralPath $gp -Encoding UTF8 -Tail 6 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
}
