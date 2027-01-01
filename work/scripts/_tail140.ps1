$fs = [IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$buf = New-Object byte[] 262144
if ($fs.Length -gt $buf.Length) { [void]$fs.Seek($fs.Length - $buf.Length, 'Begin') }
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\gp_tail140.bin', $buf[0..($n-1)])
$fs = [IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$buf = New-Object byte[] 131072
if ($fs.Length -gt $buf.Length) { [void]$fs.Seek($fs.Length - $buf.Length, 'Begin') }
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ah_tail140.bin', $buf[0..($n-1)])
'ok ' + (Get-Date -Format 'HH:mm:ss')
