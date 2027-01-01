$ErrorActionPreference='SilentlyContinue'
$out=@()
$out += '--- archhook ENC/WRAP/RGS40/GSS lines ---'
$out += (Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'ENC437|WRAP437|RGS #40|GSS #4[0-9]|RGS-OUT #40|GSS-OUT #4[0-9]|msgid=437|Enc437 hook|RAWSEND #(3[0-9]|4[0-9]) ' | Select-Object -Last 40 | ForEach-Object { $_.Line })
$out += '--- server log lines with 437 or around ---'
$sl = Get-Content 'C:\Games\QQSpeed\服务器\bin\Logs\20261227122050_log.txt' -Encoding UTF8
$hits = 0..($sl.Count-1) | Where-Object { $sl[$_] -match 'MsgID:437|异常|437' }
$out += "hits=$($hits.Count) total=$($sl.Count)"
foreach($h in ($hits | Select-Object -First 5)){ $out += "--- around line $h ---"; $out += $sl[([Math]::Max(0,$h-3))..([Math]::Min($sl.Count-1,$h+6))] }
$out += '--- server log last 15 ---'
$out += $sl[-15..-1]
$out | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_tail63c.txt' -Encoding UTF8
