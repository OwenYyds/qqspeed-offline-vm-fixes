$p='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"
"total=$($lines.Count) mtime=$((Get-Item $p).LastWriteTime.ToString('HH:mm:ss'))"
$idx = @(); for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match '协议ID=101\]'){ $idx += $i } }
"hits=" + $idx.Count
if($idx.Count -gt 0){ $k=$idx[-1]; for($j=$k-3;$j -lt [Math]::Min($lines.Count,$k+12);$j++){ $lines[$j].Substring(0,[Math]::Min(200,$lines[$j].Length)) } }
