$since = Get-Date '2026-12-26 04:50:00'
$roots = @('C:\Games\QQSpeed\QQ飞车单机版','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming','C:\Users\owen\Documents','C:\ProgramData','C:\Windows\Temp','C:\Games\QQSpeed\dumps')
foreach($r in $roots){
  Get-ChildItem -Path $r -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $since -and $_.Length -gt 0 -and $_.Length -lt 50MB } | Sort-Object LastWriteTime -Descending | Select-Object -First 40 | ForEach-Object { "{0} {1,10} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'), $_.Length, $_.FullName }
}
