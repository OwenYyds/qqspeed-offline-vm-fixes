$d = Get-ChildItem 'C:\Games\QQSpeed' -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $d) { 'dest dir missing'; exit }
$files = Get-ChildItem -LiteralPath $d.FullName -File
$sum = ($files | Measure-Object Length -Sum).Sum
$log = 'C:\Windows\Temp\robocopy_vfs_status.txt'
'DEST=' + $d.FullName
('FILES={0} SIZE_GB={1:N2}' -f $files.Count, ($sum/1GB))
'ROBOCOPY_RUNNING=' + [bool](Get-Process robocopy -ErrorAction SilentlyContinue)
