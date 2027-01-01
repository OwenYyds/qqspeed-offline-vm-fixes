$d='C:\Games\QQSpeed\服务器\bin\Kart'
$t=[IO.File]::ReadAllText((Join-Path $d '129099.yml'),[Text.Encoding]::UTF8)
$b=[Text.Encoding]::UTF8.GetBytes($t)
"LEN=$($b.Length)"
[Convert]::ToBase64String($b)
