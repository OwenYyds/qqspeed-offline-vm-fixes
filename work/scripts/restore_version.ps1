$ErrorActionPreference='Continue'
$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Get-Process -Name '点这个 别乱点','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { "stopping $($_.ProcessName) $($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
$ver = Join-Path $rel 'version.dll'; $bak = Join-Path $rel 'version.dll.bak'
if (Test-Path -LiteralPath $bak) { if (Test-Path -LiteralPath $ver) { Remove-Item -LiteralPath $ver -Force }; Rename-Item -LiteralPath $bak -NewName 'version.dll' -Force; "restored version.dll from .bak" }
"files: " + ((Get-ChildItem -LiteralPath $rel -Filter 'version.dll*' | ForEach-Object { $_.Name + ' ' + $_.Length }) -join ', ')
"sha256: " + (Get-FileHash -LiteralPath $ver -Algorithm SHA256).Hash
"--- events 1000/1001 since 02:18 ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-8)} -ErrorAction SilentlyContinue | Select-Object -First 4 TimeCreated,Id,Message | Format-List
"--- recent WER LocalDumps ---"
Get-ChildItem -Path 'C:\Games\QQSpeed\dumps' -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize
