$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
'--- plain log: lua errors / events / login result ---'
$lines | Where-Object { $_ -match 'LuaError|attempt to|nil value|ScriptEvent|OnCommonServerLogin|OnResponseLogin|ONRESPONSELOGIN2|UIGlobal|LoginGame\(|m_nLoginResult|loginResult|登录流程' } | Select-Object -Last 30 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
'--- archhook.log: INJECT / DISPATCH msgid=100 / ONRECV msgid=100 ---'
$ah='C:\Windows\Temp\archhook.log'
Select-String -LiteralPath $ah -Pattern 'INJECT|NET DISPATCH msgid=100|NET DISPATCH #\d+ MSGID=100|TK ONRECV.*msgid=100|HANDLER100' -Encoding UTF8 | Select-Object -Last 20 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(190,$_.Line.Length)) }
