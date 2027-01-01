$ErrorActionPreference='Continue'
$roots=@('C:\Games\QQSpeed','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming','C:\ProgramData','C:\Windows\Temp')
foreach($r in $roots){
  Get-ChildItem -LiteralPath $r -Recurse -ErrorAction SilentlyContinue -Force -File | Where-Object { $_.Name -match 'crash|CrashSight|\.dmp$|report\.wer' -and $_.LastWriteTime -gt (Get-Date).AddHours(-4) -and $_.Length -lt 50MB } | Select-Object -First 20 | ForEach-Object { Write-Output ($_.FullName + " | " + $_.Length + " | " + $_.LastWriteTime.ToString('HH:mm:ss')) }
}
Write-Output "=== newest dirs under game ==="
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed' -Recurse -ErrorAction SilentlyContinue -Directory | Where-Object { $_.Name -match 'crash|log|dump|report' } | Select-Object -First 20 | ForEach-Object { Write-Output $_.FullName }
