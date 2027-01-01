$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
for($i=2140;$i -le 2300;$i++){ "[$i] $($lines[$i])" }
