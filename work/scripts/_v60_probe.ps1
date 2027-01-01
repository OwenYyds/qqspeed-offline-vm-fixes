$ErrorActionPreference='SilentlyContinue'
"time " + (Get-Date -Format 'HH:mm:ss')
Get-Process -Name GameApp,QQSpeedMonitor,'点这个 别乱点','consent','WerFault' | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB threads=$($_.Threads.Count) hwnd=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)] start=$($_.StartTime.ToString('HH:mm:ss'))" }
'--- temp logs ---'
Get-ChildItem 'C:\Windows\Temp\*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
'--- archhook key ---'
if(Test-Path 'C:\Windows\Temp\archhook.log'){
  $ah=Get-Content 'C:\Windows\Temp\archhook.log' -Encoding UTF8
  "archhook lines=$($ah.Count)"
  $ah | Where-Object { $_ -match 'RGS|GSS|INJECT|FORCE flag3951c8|ReqGameSrv hook|GameSockSend hook' } | Select-Object -First 40 | ForEach-Object { if($_.Length -gt 200){$_.Substring(0,200)}else{$_} }
  '--- tail ---'
  $ah | Select-Object -Last 6 | ForEach-Object { if($_.Length -gt 200){$_.Substring(0,200)}else{$_} }
} else { 'no archhook.log' }
'--- plain ---'
if(Test-Path 'C:\Windows\Temp\game_plain.log'){
  $fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $b=New-Object byte[] ([int]$fs.Length); [void]$fs.Read($b,0,$b.Length); $fs.Close(); $s=[Text.Encoding]::GetEncoding(936).GetString($b)
  $lines=$s -split "`r?`n"
  "plain lines=$($lines.Count)"
  $lines | Where-Object { $_ -match 'ProcessLogin|LoginGame in startmenu|Login Start|RequestGameServer|OnMyReceive.*(100|437|0x1b5)|CResponseLoginPara|Login Failed|szm ' } | Select-Object -Last 25 | ForEach-Object { ($_ -replace '\s+',' ') }
} else { 'no game_plain.log' }
'--- server log tail ---'
$f=(Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
"log=$($f.Name) size=$($f.Length) mtime=$($f.LastWriteTime.ToString('HH:mm:ss'))"
Get-Content $f.FullName -Encoding Default | Where-Object { $_ -notmatch 'Uin:7776' } | Select-Object -Last 12 | ForEach-Object { if($_.Length -gt 150){$_.Substring(0,150)}else{$_} }
