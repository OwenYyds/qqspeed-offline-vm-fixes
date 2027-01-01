$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1
$p=Split-Path -Parent $g.Path
foreach($root in @($p,(Split-Path -Parent $p))){ Write-Output "ROOT=$root"; Get-ChildItem -LiteralPath $root -Force | Select-Object -First 40 | ForEach-Object { Write-Output ("  " + $_.Name + " " + ($_.PSIsContainer)) } }
