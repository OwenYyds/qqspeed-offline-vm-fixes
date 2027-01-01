$ErrorActionPreference='Continue'
function Grab($src,$dst) {
  try { $fs=[IO.File]::Open($src,'Open','Read','ReadWrite'); $buf=New-Object byte[] ($fs.Length); $n=$fs.Read($buf,0,$buf.Length); $fs.Close(); [IO.File]::WriteAllBytes($dst,$buf[0..($n-1)]); "$src -> $n" } catch { "fail $src : " + $_.Exception.Message }
}
Grab 'C:\Windows\Temp\render.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\rd143b.bin'
Grab 'C:\Windows\Temp\dbg.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbg143b.bin'
Grab 'C:\Windows\Temp\snap.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\snap143b.bin'
$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'now ' + (Get-Date -Format 'HH:mm:ss')
