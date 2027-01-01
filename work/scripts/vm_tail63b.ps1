$ErrorActionPreference='SilentlyContinue'
$out=@()
$out += '--- archhook 437/ENC lines ---'
$out += (Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'ENC437|WRAP437|msgid=437|RGS-OUT #5[0-9]|RAWSEND' | Select-Object -Last 25 | ForEach-Object { $_.Line })
$out += '--- plain around 437 ---'
$t = Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8
$idx = 0..($t.Count-1) | Where-Object { $t[$_] -match 'RequestGameServer MsgID:437' } | Select-Object -Last 1
$out += "idx=$idx total=$($t.Count)"
if($idx){ $out += $t[([Math]::Max(0,$idx-6))..([Math]::Min($t.Count-1,$idx+25))] }
$out += '--- plain keyword counts ---'
foreach($k in @('协议ID=437','OnMyReceive 协议ID=437','正在为您更新背包数据','背包数据','CItemDataMgr 添加','LuaError','RequestGameServer MsgID:437','RequestGameServer')){ $c=($t | Select-String -SimpleMatch $k).Count; $out += "$k=$c" }
$out += '--- server logs ---'
$fs = Get-ChildItem 'C:\Games\QQSpeed' -Recurse -Filter '*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 2
foreach($f in $fs){ $out += "file=$($f.FullName) size=$($f.Length) mtime=$($f.LastWriteTime)"; $out += ($f | Get-Content -Tail 30) }
$out | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_tail63b.txt' -Encoding UTF8
