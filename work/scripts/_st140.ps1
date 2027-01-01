$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
foreach ($f in 'archhook.log','game_plain.log') { $i = Get-Item "C:\Windows\Temp\$f" -ErrorAction SilentlyContinue; if ($i) { "$f $($i.Length) $($i.LastWriteTime.ToString('HH:mm:ss'))" } }
'now ' + (Get-Date -Format 'HH:mm:ss')
