$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len=[int][Math]::Min(400000,$fs.Length)
$fs.Seek(-$len,'End')|Out-Null
$b=New-Object byte[] $len
$fs.Read($b,0,$len)|Out-Null
$fs.Close()
$t=$enc.GetString($b)
$lines=$t -split "`r?`n"
"total_lines_in_chunk=$($lines.Length) last=$($lines[-1].Substring(0,[Math]::Min(120,$lines[-1].Length)))"
$lines | Where-Object { $_ -match 'GotoUIScreen|NotifyGameBegin|InitTecentCar|MapID|动作 激活|结算|ProcGameOver|CResponseEnterRoomPara|PHYS|KPLOAD|LUA BRIDGE|V15' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
