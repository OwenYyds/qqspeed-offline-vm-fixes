$f='C:\Games\QQSpeed\QQ飞车单机版\Logs\12_26_23_58_04_8460_dreamland.log'
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::UTF8); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
Write-Output ("total lines=" + $lines.Count)
$pat='FillChannel|LoadRoomData FAILED|startMenu Delay|OnMyReceive|ProcessLogin|GotoUIScreen|UpdateMoney|RequestGameServer|Login Start|发送 CRequestLoginPara|背包|抓包|ResponseLogin|登录流程|登陆校验异常|SetTitle|OnReceive'
for($i=0;$i -lt $lines.Count;$i++){
  if($lines[$i] -match $pat){ Write-Output ("{0}: {1}" -f ($i+1), $lines[$i].Substring(0,[Math]::Min(230,$lines[$i].Length))) }
}
Write-Output "=== TAIL 40"
$lines | Select-Object -Last 40 | ForEach-Object { Write-Output $_.Substring(0,[Math]::Min(230,$_.Length)) }
