$ErrorActionPreference='Continue'
function Grab($src,$dst) {
  try { $fs=[IO.File]::Open($src,'Open','Read','ReadWrite'); $buf=New-Object byte[] ($fs.Length); $n=$fs.Read($buf,0,$buf.Length); $fs.Close(); [IO.File]::WriteAllBytes($dst,$buf[0..($n-1)]); "$src -> $n" } catch { "fail $src : " + $_.Exception.Message }
}
Grab 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ah141.bin'
Grab 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\gp141.bin'
Grab 'C:\Windows\Temp\s2c_dump.bin' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\s2c141.bin'
Grab 'C:\Windows\Temp\c2s_dump.bin' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\c2s141.bin'
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; Grab $lg.FullName '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\srv141.bin' }
$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'now ' + (Get-Date -Format 'HH:mm:ss')
