$ErrorActionPreference='SilentlyContinue'
$out=@()
$out += '--- archhook interesting ---'
$out += (Get-Content 'C:\Windows\Temp\archhook.log' -Tail 600 | Select-String -Pattern 'ENC437|WRAP437|WRAPCHK|RGS #|GSS #|RGS-OUT|GSS-OUT|RAWSEND|Enc437 hook|WrapChk' | Select-Object -Last 40 | ForEach-Object { $_.Line })
$out += '--- archhook tail 5 ---'
$out += Get-Content 'C:\Windows\Temp\archhook.log' -Tail 5
$out += '--- game_plain tail 25 ---'
$out += Get-Content 'C:\Windows\Temp\game_plain.log' -Tail 25
$out += '--- game_plain keywords ---'
$t = Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8
foreach($k in @('OnMyReceive','协议ID=437','RequestGameServer MsgID:437','正在为您更新背包数据','背包数据','CItemDataMgr 添加','CreateOtherModule finished','ProcessLogin Begin','LuaError')){ $c=($t | Select-String -SimpleMatch $k).Count; $out += "$k=$c" }
$out += '--- server log latest ---'
$f = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$out += "file=$($f.Name) size=$($f.Length) mtime=$($f.LastWriteTime)"
$out += ($f | Get-Content -Tail 40)
$out | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_tail63.txt' -Encoding UTF8
