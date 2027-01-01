$ErrorActionPreference='Continue'
$sg='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\AntiCheatExpert\SGuard\x64'
Get-Process SGuard64,SGuardUpdate64 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 300
$exe=Join-Path $sg 'SGuardUpdate64.exe'
$args=@('load','-qos=tqos.gamesafe.qq.com','-svr=cschannel.anticheatexpert.com','-gid=4','-stype=0','-accout_type=1015','-uin=0006ec14c43358b8354d0d','-ip=180.102.211.42','-ip=36.155.202.119','-ip=122.96.96.251','-ip=14.22.9.201','-ip=120.232.27.62','-ip=157.148.45.163','-ip=42.81.179.246','-ip=111.30.185.235','-ip=220.194.120.73','-port=10012','-port=443','-port=80')
$p=Start-Process -FilePath $exe -ArgumentList $args -WorkingDirectory $sg -PassThru
Write-Output ("started pid="+$p.Id)
$ok=$p.WaitForExit(20000)
if($ok){ Write-Output ("exited code="+$p.ExitCode) } else { Write-Output "still running after 20s" }
Start-Sleep -Milliseconds 500
Write-Output "=== processes"
Get-Process | Where-Object {$_.Name -match 'SGuard|ACE'} | ForEach-Object { Write-Output ("proc "+$_.Name+" pid="+$_.Id+" wsMB="+[int]($_.WorkingSet64/1MB)+" start="+$_.StartTime.ToString('HH:mm:ss')) }
Write-Output "=== services"
sc.exe query "AntiCheatExpert Service" 2>&1 | Select-Object -First 5 | ForEach-Object { Write-Output $_ }
sc.exe qc "AntiCheatExpert Service" 2>&1 | Select-Object -First 8 | ForEach-Object { Write-Output $_ }
Write-Output "=== sguard files"
Get-ChildItem $sg -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { Write-Output ($_.Name+" "+$_.Length+" "+$_.LastWriteTime.ToString('HH:mm:ss')) }
Write-Output "=== programdata"
Get-ChildItem 'C:\ProgramData\AntiCheatExpert' -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { Write-Output ($_.FullName+" "+$_.Length+" "+$_.LastWriteTime.ToString('HH:mm:ss')) }
Write-Output "=== recent System 7000/7045"
Get-WinEvent -FilterHashtable @{LogName='System';StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Where-Object {$_.Id -in 7000,7045,7034} | Select-Object -First 5 | ForEach-Object { Write-Output ($_.TimeCreated.ToString('HH:mm:ss')+" id="+$_.Id+" "+$_.Message.Substring(0,[Math]::Min(160,$_.Message.Length))) }
