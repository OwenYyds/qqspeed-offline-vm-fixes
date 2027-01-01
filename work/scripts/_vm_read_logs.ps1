$ErrorActionPreference='SilentlyContinue'
$o=New-Object System.Collections.ArrayList
[void]$o.Add('=== time ' + (Get-Date -Format 'HH:mm:ss'))
[void]$o.Add('--- procs ---')
Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { [void]$o.Add("proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB hwnd=$($_.MainWindowHandle)") }
[void]$o.Add('--- plain key lines ---')
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $b=New-Object byte[] ([int]$fs.Length); [void]$fs.Read($b,0,$b.Length); $fs.Close(); $s=[Text.Encoding]::GetEncoding(936).GetString($b)
$lines=$s -split "`r?`n"
[void]$o.Add("plain lines=$($lines.Count) bytes=$($b.Length)")
$pat='ProcessLogin|Login Start|RequestGameServer|FillChannel|LoginGame in startmenu|Login Failed|LOGINSUCCESSED|OnMyReceive.*(100|437|0x1b5)|CResponseLoginPara|szm '
$lines | Where-Object { $_ -match $pat } | Select-Object -Last 40 | ForEach-Object { [void]$o.Add(($_ -replace '\s+',' ')) }
[void]$o.Add('--- plain tail ---')
$lines | Select-Object -Last 4 | ForEach-Object { [void]$o.Add(($_ -replace '\s+',' ')) }
[void]$o.Add('--- last 40 lines before waiting-for-loader repeats ---')
$w = @(); for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -notmatch 'Waitting for loader'){ $w += $i } }
if($w.Count -gt 0){ $last=$w[$w.Count-1]; $from=[Math]::Max(0,$last-35); $lines[$from..$last] | ForEach-Object { [void]$o.Add(($_ -replace '\s+',' ')) } }
[void]$o.Add('--- archhook grep ---')
$ah=Get-Content 'C:\Windows\Temp\archhook.log' -Encoding UTF8
[void]$o.Add("archhook lines=$($ah.Count)")
$ah | Where-Object { $_ -match 'RGS|GSS|INJECT|ReqGameSrv hook|GameSockSend hook|RESUME|LuaLoad' } | Select-Object -First 60 | ForEach-Object { [void]$o.Add($_) }
[void]$o.Add('--- archhook tail ---')
$ah | Select-Object -Last 8 | ForEach-Object { [void]$o.Add($_) }
[IO.File]::WriteAllLines('C:\Windows\Temp\vm_state.txt', $o, (New-Object Text.UTF8Encoding $false))
