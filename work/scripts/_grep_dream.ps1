$f='C:\Games\QQSpeed\QQ飞车单机版\Logs\12_27_01_05_20_8988_dreamland.log'
$fi=Get-Item -LiteralPath $f; 'size='+$fi.Length+' mtime='+$fi.LastWriteTime
foreach($pat in 'FillChannel','正在为您更新背包','频道没有服务器','ProcessLogin','收到 CResponseLoginPara','OnCommonServerLogin','ResponseLogin','登录流程','LoginGame','UpdateMoney','OnMyReceive') {
  $m = Select-String -LiteralPath $f -Pattern $pat -Encoding Default
  '--- {0} : {1}' -f $pat, $m.Count
  $m | Select-Object -Last 4 | ForEach-Object { '  L{0}: {1}' -f $_.LineNumber, ($_.Line.Substring(0,[Math]::Min(200,$_.Line.Length))) }
}
'=== tail 25'
Get-Content -LiteralPath $f -Tail 25 -Encoding Default | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
