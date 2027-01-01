$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
"total=$($lines.Count)"
$prev=''; $rep=0
for($i=0;$i -lt $lines.Count;$i++){
  $l=$lines[$i]
  if($l -match 'ProcessLogin|CResponseLoginPara|Login Start|Login Failed|LOGINSUCCESSED|OnMyReceive|GotoUIScreen|FillChannel|LoadRoomData|startMenu Delay|LoginGame in|SetChannel|OnCommonServerLogin|ScriptEvent|OnResponseLogin2|UIGlobal\.|OnResponseLogin|没有服务器|更新背包|roomsel|RoomSearch|m_nLoginResult'){
    $k=($l -replace '^\[\d+\]\[L\d\]\[[^\]]+\] ','')
    if($k -eq $prev){ $rep++ } else { if($rep -gt 0){ "    ... repeated $rep more" }; $rep=0; "$i :: " + $l.Substring(0,[Math]::Min(185,$l.Length)) }
    $prev=$k
  }
}
if($rep -gt 0){ "    ... repeated $rep more" }
