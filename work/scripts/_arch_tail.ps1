$p='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite')
$len=$fs.Length; $take=[Math]::Min(4000000,$len); $fs.Seek(-$take,'End') | Out-Null
$buf=New-Object byte[] $take; [void]$fs.Read($buf,0,$take); $fs.Close()
$t=[Text.Encoding]::GetEncoding(936).GetString($buf)
$lines=$t -split "`r?`n"
"len=$len lines_in_tail=$($lines.Count)"
"=== lines with 5204 (last 20) ==="
$lines | Where-Object { $_ -match '5204' } | Select-Object -Last 20
"=== last 12 lines ==="
$lines | Select-Object -Last 12
