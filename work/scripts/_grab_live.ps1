$ErrorActionPreference='Continue'
$fs = [IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$buf = New-Object byte[] 2097152
if ($fs.Length -gt $buf.Length) { [void]$fs.Seek($fs.Length - $buf.Length, 'Begin') }
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\live_ah.bin', $buf[0..($n-1)])
$fs = [IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$buf = New-Object byte[] 4194304
if ($fs.Length -gt $buf.Length) { [void]$fs.Seek($fs.Length - $buf.Length, 'Begin') }
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\live_gp.bin', $buf[0..($n-1)])
'grabbed ah=' + (Get-Item 'C:\Windows\Temp\archhook.log').Length + ' gp=' + (Get-Item 'C:\Windows\Temp\game_plain.log').Length + ' at ' + (Get-Date -Format 'HH:mm:ss')
