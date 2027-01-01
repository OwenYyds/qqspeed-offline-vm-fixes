$p='C:\Games\QQSpeed\QQ飞车单机版\DirSvrInfo1.ini'
$b=[IO.File]::ReadAllBytes($p)
"len=$($b.Length)"
"hex=" + (($b | ForEach-Object { $_.ToString('X2') }) -join ' ')
"unicode=[" + [Text.Encoding]::Unicode.GetString($b) + "]"
"ascii=[" + [Text.Encoding]::ASCII.GetString($b) + "]"
"--- netstat ---"
Get-NetTCPConnection -OwningProcess (Get-Process GameApp).Id -ErrorAction SilentlyContinue | ForEach-Object { "tcp local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) state=$($_.State)" }
