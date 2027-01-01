$p='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"
"total=$($lines.Count)"
foreach($pat in 'FillChannel','LoadRoomData','频道','背包','CResponseLoginPara','CreateOtherModule finished','TopListMgr::Create','Assertion failed','DECODE','登陆校验异常','UpdateMoney'){
  $m = $lines | Where-Object { $_ -match $pat }
  "### $pat : $($m.Count)"
  $m | Select-Object -Last 4 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
}
