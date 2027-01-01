$fs = [System.IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$len = $fs.Length
$take = [Math]::Min($len, 4000000)
$fs.Seek($len-$take,'Begin') | Out-Null
$buf = New-Object byte[] $take
[void]$fs.Read($buf,0,$take)
$fs.Close()
$txt = [System.Text.Encoding]::Default.GetString($buf)
$lines = $txt -split "`n" | Where-Object { $_ -match 'GOTO-SCREEN|KARTPHYS|DBPATCH|DIRECT100' }
"len=$len"
($lines | Select-Object -Last 40) -join "`n"
