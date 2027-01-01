$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\服务器'
$files = Get-ChildItem -Path $root -Recurse -File | Where-Object { $_.Length -lt 5MB -and $_.Extension -notin '.exe','.dll','.log','.db' }
'files_scanned=' + $files.Count
$hits = $files | Select-String -Pattern 'ShapeSuitLevel' -List
foreach($h in $hits){ $h.Path + ' : ' + $h.LineNumber + ' : ' + $h.Line.Substring(0,[Math]::Min(80,$h.Line.Length)) }
