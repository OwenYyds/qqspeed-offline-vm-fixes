$a=[datetime]'2026-12-27 00:54:45'; $b=[datetime]'2026-12-27 00:55:30'
Get-ChildItem 'C:\Games','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming','C:\Windows\Temp','C:\ProgramData' -Recurse -File -ErrorAction SilentlyContinue |
  Where-Object { $_.LastWriteTime -ge $a -and $_.LastWriteTime -le $b } |
  Sort-Object LastWriteTime | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" }
