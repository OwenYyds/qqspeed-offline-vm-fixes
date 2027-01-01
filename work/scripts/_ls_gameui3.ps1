Get-ChildItem 'C:\Games\QQSpeed' -Directory -Recurse -Filter 'uires' -ErrorAction SilentlyContinue | Select-Object -First 5 | ForEach-Object { $_.FullName }
"--- search gameui* under Res ---"
Get-ChildItem 'C:\Games\QQSpeed' -Directory -Recurse -Filter 'gameui*' -ErrorAction SilentlyContinue | Select-Object -First 10 | ForEach-Object { $_.FullName }
