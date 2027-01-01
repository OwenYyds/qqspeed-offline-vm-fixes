$p='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite')
$len=$fs.Length
$take=[Math]::Min(120000,$len)
$fs.Seek($len-$take,'Begin') | Out-Null
$buf=New-Object byte[] $take
$n=$fs.Read($buf,0,$take)
$fs.Close()
$t=[Text.Encoding]::UTF8.GetString($buf,0,$n)
$ls=$t -split "`n"
Write-Output ("len=" + $len + " lines_in_tail=" + $ls.Count)
$ls | Select-Object -Last 45 | ForEach-Object { Write-Output ("TAIL| " + $_.TrimEnd()) }
