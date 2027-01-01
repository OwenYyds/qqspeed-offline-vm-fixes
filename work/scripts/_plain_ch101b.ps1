$p='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"
$m = $lines | Where-Object { $_ -match 'OnMyReceive|协议ID=101|101\]' }
"hits=" + $m.Count
$m | Select-Object -Last 25 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
