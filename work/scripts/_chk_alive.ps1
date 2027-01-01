$g = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + 'MB start=' + $g.StartTime.ToString('HH:mm:ss') + ' title=[' + $g.MainWindowTitle + ']' } else { 'GameApp: none' }
'now ' + (Get-Date -Format 'HH:mm:ss')
