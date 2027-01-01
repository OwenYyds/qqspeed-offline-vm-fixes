$since = (Get-Date).AddHours(-3)
'now=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
'--- top-level dirs matching crash/tencent ---'
Get-ChildItem -Path "$env:LOCALAPPDATA","$env:APPDATA","$env:PROGRAMDATA","C:\Users\owen\AppData\LocalLow" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Crash|sight|Bugly|Ten(Cent)?|ACE|AntiCheat|TP' } | ForEach-Object { $_.FullName }
'--- dmp files (last 3h) ---'
$roots = @("$env:LOCALAPPDATA","$env:APPDATA","$env:PROGRAMDATA","C:\Windows\Temp","C:\Users\owen\AppData\LocalLow")
foreach ($r in $roots) {
  Get-ChildItem -LiteralPath $r -Recurse -Force -ErrorAction SilentlyContinue -Include *.dmp,*.mdmp,*.dump |
    Where-Object { $_.LastWriteTime -gt $since } | ForEach-Object { '{0}  {1}  {2}' -f $_.LastWriteTime.ToString('HH:mm:ss'), $_.Length, $_.FullName }
}
'--- CrashSight dirs listing (recent files) ---'
foreach ($d in (Get-ChildItem -Path "$env:LOCALAPPDATA","$env:APPDATA","$env:PROGRAMDATA" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'CrashSight|CrashReport|Bugly' })) {
  'DIR: ' + $d.FullName
  Get-ChildItem -LiteralPath $d.FullName -Recurse -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 25 | ForEach-Object { '  {0}  {1}  {2}' -f $_.LastWriteTime.ToString('MM-dd HH:mm:ss'), $_.Length, $_.FullName }
}
'--- done ---'
