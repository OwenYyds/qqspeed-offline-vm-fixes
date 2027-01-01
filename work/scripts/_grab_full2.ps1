$fs = [IO.File]::Open('C:\Windows\Temp\archhook.log','Open','Read','ReadWrite')
$buf = New-Object byte[] ($fs.Length)
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ah_full.bin', $buf)
"ah $n"
$fs = [IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$buf = New-Object byte[] ($fs.Length)
$n = $fs.Read($buf, 0, $buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\gp_full.bin', $buf)
"gp $n"
$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'now ' + (Get-Date -Format 'HH:mm:ss')
