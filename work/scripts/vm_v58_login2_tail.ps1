$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
"total=$($lines.Count)"
$idx=-1
for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match 'Login Start Reconnect:0, Type:2'){ $idx=$i } }
"idx_type2=$idx"
if($idx -ge 0){
  $lines[($idx-3)..([Math]::Min($idx+60,$lines.Count-1))] | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
}
'--- search events ---'
$lines | Where-Object { $_ -match 'ScriptEvent|OnResponseLogin|ONRESPONSELOGIN2|OnCommonServerLogin|CResponseLoginPara|协议ID=100|ProcessLogin|Login Failed|LOGINSUCCESSED' } | Select-Object -Last 25 | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
