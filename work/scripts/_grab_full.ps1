$fs = [IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$buf = New-Object byte[] ($fs.Length)
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ah_full.bin', $buf)
"copied ah_full $n"
