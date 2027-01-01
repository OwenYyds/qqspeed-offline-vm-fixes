Get-ChildItem 'C:\Games\QQSpeed' -Recurse -File -Include *.vfs,*.vfsidx,*.res,*.pak -ErrorAction SilentlyContinue | ForEach-Object { "{0,12:N0} {1}" -f $_.Length,$_.FullName }
'--- release_for_32 top ---'
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\release_for_32' -ErrorAction SilentlyContinue | Select-Object -First 15 | ForEach-Object { "{0,12:N0} {1}" -f $_.Length,$_.Name }
