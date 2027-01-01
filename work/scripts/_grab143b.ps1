$ErrorActionPreference='Continue'
function Grab($src,$dst) {
  try { $fs=[IO.File]::Open($src,'Open','Read','ReadWrite'); $buf=New-Object byte[] ($fs.Length); $n=$fs.Read($buf,0,$buf.Length); $fs.Close(); [IO.File]::WriteAllBytes($dst,$buf[0..($n-1)]); "$src -> $n" } catch { "fail $src : " + $_.Exception.Message }
}
Grab 'C:\Windows\Temp\archhook.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\ah143b.bin'
Grab 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\gp143b.bin'
Grab 'C:\Windows\Temp\s2c_dump.bin' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\s2c143b.bin'
Grab 'C:\Windows\Temp\c2s_dump.bin' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\c2s143b.bin'
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; Grab $lg.FullName '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\srv143b.bin' }
$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'dll sha=' + (Get-FileHash 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\libtcmalloc_minimal.dll' -Algorithm SHA256).Hash
'now ' + (Get-Date -Format 'HH:mm:ss')
