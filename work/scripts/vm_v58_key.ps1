$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
'lines=' + $lines.Count
'--- ProcessLogin / ResponseLogin / OnMyReceive / FillChannel / GotoUIScreen / loginResult ---'
$lines | Where-Object { $_ -match 'ProcessLogin|ResponseLogin|OnMyReceive|FillChannel|GotoUIScreen|loginResult|Login Failed|LoginGame|SetChannel|没有服务器|更新背包|roomsel|RoomList|LoadRoomData' } | Select-Object -Last 40 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
'--- tail 12 ---'
$lines | Select-Object -Last 12 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
