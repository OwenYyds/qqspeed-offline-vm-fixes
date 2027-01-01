$ErrorActionPreference='Continue'
$all=Get-Process GameApp; $all | ForEach-Object {"PROC {0} ws={1} hwnd={2} path={3}" -f $_.Id,[int]($_.WorkingSet64/1MB),$_.MainWindowHandle,$_.Path}; $g=$all|Sort-Object WorkingSet64 -Descending|Select-Object -First 1; $root=Split-Path -Parent $g.Path; "ROOT=$root"
Get-ChildItem -LiteralPath $root -File | Where-Object {$_.Extension -eq '.vfs' -or $_.Name -match 'vfs|config'} | Sort-Object Name | ForEach-Object { "FILE {0} {1}" -f $_.Name,$_.Length }
foreach($d in @('Res','res','Resbin','localcfg')){ $p=Join-Path $root $d; if(Test-Path -LiteralPath $p){"DIR $p"; Get-ChildItem -LiteralPath $p -Force | Select-Object -First 40 | ForEach-Object {"  {0} {1}" -f $_.Name,$_.Length}} }
