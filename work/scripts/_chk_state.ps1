$ErrorActionPreference='Continue'
$g = Get-Process GameApp -ErrorAction SilentlyContinue
if ($g) { 'GameApp pid=' + $g.Id + ' ws=' + [int]($g.WorkingSet64/1MB) + ' start=' + $g.StartTime.ToString('HH:mm:ss') } else { 'GameApp: none' }
$s = Get-Process | Where-Object { $_.ProcessName -like '*服务器*' -or $_.ProcessName -like '*Speed*' } | Select-Object -First 5
foreach ($p in $s) { 'proc: ' + $p.Id + ' ' + $p.ProcessName }
Get-ChildItem 'C:\Windows\Temp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { 'LOG ' + $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
'now ' + (Get-Date -Format 'HH:mm:ss')
