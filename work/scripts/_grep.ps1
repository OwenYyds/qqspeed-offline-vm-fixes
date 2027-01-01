$ErrorActionPreference='SilentlyContinue'
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len=[int][Math]::Min(400000,$fs.Length)
$fs.Seek(-$len,'End')|Out-Null
$b=New-Object byte[] $len
$fs.Read($b,0,$len)|Out-Null
$fs.Close()
$t=$enc.GetString($b)
$lines=$t -split "`r?`n"
"total=$($lines.Count)"
$i=0
$lines | Where-Object { $_ -match '选择地图|地图|赛道|MapSelect|SelectMap|RoomMap|GetMap|MapList|驾照|License|解锁|CResponse.*Map|RequestGameServer MsgID' } | Select-Object -Last 80 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
