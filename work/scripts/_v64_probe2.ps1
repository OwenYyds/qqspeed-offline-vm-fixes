$ErrorActionPreference='SilentlyContinue'
$o=@()
$o += '--- procs ---'
$o += Get-Process GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) start=$($_.StartTime.ToString('HH:mm:ss'))" }
$o += '--- archhook TK437/ENC437/WRAP437/WRAPCHK 437/437 lines ---'
$o += Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'TK437|ENC437|WRAP437|msgid=437|msgid=0x1b5' -Encoding ascii | ForEach-Object { $_.Line } | Select-Object -Last 30
$pl='C:\Windows\Temp\game_plain.log'
$fi=Get-Item $pl
$o += "--- plain size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss')) lines=$((Get-Content $pl -Encoding Default | Measure-Object -Line).Lines) ---"
$o += '--- plain 437 lines ---'
$o += Select-String -Path $pl -Pattern '协议ID=437|MsgID:437|MsgID=437|CResponseGetPlayerItemPara|未登记的item' -Encoding Default | ForEach-Object { "$($_.LineNumber): $($_.Line)" } | Select-Object -First 12
$o += '--- plain 背包数据/没有服务器/FillChannel/LoadRoomData lines ---'
$o += Select-String -Path $pl -Pattern '正在为您更新背包数据|当前频道没有服务器|FillChannel|LoadRoomData|背包数据' -Encoding Default | ForEach-Object { "$($_.LineNumber): $($_.Line)" } | Select-Object -Last 30
$o += '--- plain tail 25 ---'
$o += Get-Content $pl -Tail 25 -Encoding Default
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v64_probe2.txt' -Encoding UTF8
Copy-Item -LiteralPath $pl -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_v64.log' -Force
