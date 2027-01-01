$root='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
"root exists: " + (Test-Path $root)
Get-ChildItem $root -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }
"--- Res children ---"
Get-ChildItem "$root\Res" -ErrorAction SilentlyContinue | Select-Object -First 30 | ForEach-Object { $_.Name + ' ' + $_.Mode }
"--- find gameuiView.lua ---"
Get-ChildItem 'C:\Games\QQSpeed' -Recurse -Filter 'gameuiView.lua' -ErrorAction SilentlyContinue | Select-Object -First 5 | ForEach-Object { $_.FullName + ' ' + $_.Length }
