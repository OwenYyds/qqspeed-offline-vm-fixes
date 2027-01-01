param([int]$n=20,[string]$f='C:\Windows\Temp\game_plain.log',[int]$max=200)
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$buf=New-Object System.Collections.Generic.List[string]
$cnt=0
while(($l=$sr.ReadLine()) -ne $null){ $cnt++; $buf.Add($l); if($buf.Count -gt 4000){ $buf.RemoveAt(0) } }
$sr.Close(); $fs.Close()
"total_lines=$cnt"
$buf | Select-Object -Last $n | ForEach-Object { $_.Substring(0,[Math]::Min($max,$_.Length)) }
