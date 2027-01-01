$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
$lines | Select-String -Pattern 'GameSocket.cpp|SendMsg|发送|RequestLogin|CRequestLogin|CNotifyLoginMsgPara' | Select-Object -First 80 | ForEach-Object { $_.Line }
