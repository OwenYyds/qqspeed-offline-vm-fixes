$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
"total=$($lines.Count)"
$keys='CNotifyLoginMsgPara|RequestGameServer|MsgID:|RequestLogin|LoginGameServer|Login Start|Waitting for loader|ThreadLoadUI End|CreateOtherModule|初始化10|初始化11|初始化12'
$hit=@(); for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match $keys){ $hit+=$i } }
"hits=$($hit.Count)"
$hit | Select-Object -First 30 | ForEach-Object { "[$_] $($lines[$_])" }
'--- last 80 lines ---'
$lines | Select-Object -Last 80
