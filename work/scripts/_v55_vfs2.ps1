Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Directory | ForEach-Object { $_.FullName }
'--- vfs ---'
Get-ChildItem 'C:\Games\QQSpeed' -Recurse -File -Filter *.vfs -ErrorAction SilentlyContinue | ForEach-Object { "{0,12:N0} {1}" -f $_.Length,$_.FullName }
'--- res dirs ---'
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -Directory -Filter res -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
