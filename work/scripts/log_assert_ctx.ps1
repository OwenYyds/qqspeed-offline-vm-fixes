$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
for($i=0;$i -lt $lines.Count;$i++){
  if($lines[$i] -match 'Assertion failed|DECODE|CNotifyLoginMsgPara|Login Start|ThreadLoadUI End|LoadWithQQInfo|RequestGameServer|GameSocket.cpp:463'){
    $a=[Math]::Max(0,$i-1); $b=[Math]::Min($lines.Count-1,$i+2)
    for($j=$a;$j -le $b;$j++){ "[$j] $($lines[$j])" }
    "----"
  }
}
