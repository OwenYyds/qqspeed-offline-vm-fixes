$ErrorActionPreference='Continue'
function Grab($src,$dst) {
  try { $fs=[IO.File]::Open($src,'Open','Read','ReadWrite'); $buf=New-Object byte[] ($fs.Length); $n=$fs.Read($buf,0,$buf.Length); $fs.Close(); [IO.File]::WriteAllBytes($dst,$buf[0..($n-1)]); "$src -> $n" } catch { "fail $src : " + $_.Exception.Message }
}
$d='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
Grab 'C:\Windows\Temp\archhook.log' ($d+'\v146b_archhook.log')
Grab 'C:\Windows\Temp\game_plain.log' ($d+'\v146b_game_plain.log')
Grab 'C:\Windows\Temp\s2c_dump.bin' ($d+'\v146b_s2c_dump.bin')
Grab 'C:\Windows\Temp\c2s_dump.bin' ($d+'\v146b_c2s_dump.bin')
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { try { $fs=[IO.File]::Open($lg.FullName,'Open','Read','ReadWrite'); $buf=New-Object byte[] ($fs.Length); $n=$fs.Read($buf,0,$buf.Length); $fs.Close(); [IO.File]::WriteAllBytes(($d+'\v146b_srvlog.bin'),$buf[0..($n-1)]); 'srvlog ' + $lg.Name + ' -> ' + $n } catch { 'srvlog fail ' + $_.Exception.Message } }
$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'now ' + (Get-Date -Format 'HH:mm:ss')
