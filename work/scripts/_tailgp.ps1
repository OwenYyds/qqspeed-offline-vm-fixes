$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len=$fs.Length; $n=[Math]::Min(20000,$len); $fs.Seek($len-$n,'Begin')|Out-Null
$buf=New-Object byte[] $n; $fs.Read($buf,0,$n)|Out-Null; $fs.Close()
$txt=[Text.Encoding]::GetEncoding(936).GetString($buf)
$lines=$txt -split "`r?`n"
$lines | Select-Object -Last 30 | ForEach-Object { $_.Substring(0,[Math]::Min(150,$_.Length)) }
