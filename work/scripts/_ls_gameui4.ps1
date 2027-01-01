Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { $_.Path + ' | ' + (Split-Path $_.Path) }
$p=(Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1)
if ($p) { $d=Split-Path $p.Path; "dir=" + $d; Get-ChildItem $d -Directory | Select -First 20 | ForEach-Object { $_.Name } }
