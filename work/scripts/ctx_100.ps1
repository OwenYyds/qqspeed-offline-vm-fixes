$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match 'ID: 100 DECODE'){ $s=[Math]::Max(0,$i-25); $e=[Math]::Min($lines.Count-1,$i+25); for($j=$s;$j -le $e;$j++){ "[$j] $($lines[$j])" } } }
