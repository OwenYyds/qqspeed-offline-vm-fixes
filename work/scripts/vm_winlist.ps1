$out=@()
Get-Process | Where-Object { $_.MainWindowTitle -ne '' } | ForEach-Object { $out += ("pid={0} name={1} title=[{2}]" -f $_.Id,$_.ProcessName,$_.MainWindowTitle) }
$out += '--- procs ---'
Get-Process | Where-Object { $_.ProcessName -match 'Game|QQ|点|Speed|Launcher' } | ForEach-Object { $out += ("pid={0} name={1} ws={2}MB title=[{3}]" -f $_.Id,$_.ProcessName,[int]($_.WorkingSet64/1MB),$_.MainWindowTitle) }
$out | Set-Content 'Y:\work\evidence\winlist.txt' -Encoding UTF8
