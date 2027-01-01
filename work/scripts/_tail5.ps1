$fs = [System.IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len = $fs.Length
$take = [Math]::Min($len, 400000)
$fs.Seek($len-$take,'Begin') | Out-Null
$buf = New-Object byte[] $take
[void]$fs.Read($buf,0,$take)
$fs.Close()
$txt = [System.Text.Encoding]::Default.GetString($buf)
$lines = $txt -split "`n"
"len=$len lines=$($lines.Count)"
($lines | Select-Object -Last 260) -join "`n"
