$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
"lines=$($lines.Count)"
$lines | Select-String -Pattern '协议ID=100\b|ID: 100\b|MsgID:100\b|MsgID: 100\b|CResponseLoginPara|CreateOtherModule|初始化10|初始化11|初始化12|OnCommonServerLogin|ScriptEvent' | Select-Object -First 80 | ForEach-Object { $_.Line }
