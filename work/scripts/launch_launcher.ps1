$d='C:\Games\QQSpeed\QQ飞车单机版'
Remove-Item 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue
$p=Start-Process -FilePath "$d\点这个 别乱点.exe" -WorkingDirectory $d -PassThru
"started launcher pid=$($p.Id)"
Start-Sleep -Seconds 18
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp yet" }
"--- archhook connect lines ---"
if(Test-Path 'C:\Windows\Temp\archhook.log'){ Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'CALL connect|CALL sendto|native hooks' | Select-Object -First 25 | ForEach-Object { $_.Line } }
"--- tcp ---"
Get-NetTCPConnection -OwningProcess $g.Id -ErrorAction SilentlyContinue | ForEach-Object { "tcp local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) state=$($_.State)" }
