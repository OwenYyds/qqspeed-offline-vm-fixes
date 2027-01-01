$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\QQ飞车单机版'
"--- top dirs"
Get-ChildItem $root -Directory | Select-Object -ExpandProperty Name
"--- files with szm/startMenu in name"
Get-ChildItem $root -Recurse -File -Include '*szm*','*startMenu*','*StartMenu*' | Select-Object -First 30 | ForEach-Object { $_.FullName }
"--- Res exists? "
Test-Path (Join-Path $root 'Res')
