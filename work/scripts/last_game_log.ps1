$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
"total=$($lines.Count)"
$lines | Select-Object -Last 90
