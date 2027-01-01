$since = Get-Date '2026-12-26 23:50:00'
Get-ChildItem -Path 'C:\Games','C:\Windows\Temp','C:\Users\owen\Documents','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming' -Recurse -File -ErrorAction SilentlyContinue |
  Where-Object { $_.LastWriteTime -gt $since -and $_.Length -gt 100 -and $_.Length -lt 60MB -and $_.Extension -match '\.(log|txt)$' } |
  Sort-Object LastWriteTime | Select-Object -Last 30 | ForEach-Object { "{0}  {1}  {2}" -f $_.LastWriteTime.ToString('MM-dd HH:mm:ss'), $_.Length, $_.FullName }
