$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(!$g){ "no GameApp"; exit }
$c1=$g.CPU; Start-Sleep -Seconds 2; $g.Refresh(); $c2=$g.CPU
"GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) cpu=$($g.CPU) delta2s=$([math]::Round($c2-$c1,2)) responding=$($g.Responding)"
"--- threads ---"
$g.Threads | Sort-Object TotalProcessorTime -Descending | Select-Object -First 12 | ForEach-Object { "tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) cpu=$([math]::Round($_.TotalProcessorTime.TotalSeconds,2))" }
"--- tcp ---"
Get-NetTCPConnection -OwningProcess $g.Id -ErrorAction SilentlyContinue | ForEach-Object { "tcp local=$($_.LocalAddress):$($_.LocalPort) remote=$($_.RemoteAddress):$($_.RemotePort) state=$($_.State)" }
"--- recent files (game dir, 5 min) ---"
$cut=(Get-Date).AddMinutes(-5)
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $cut } | Sort-Object LastWriteTime -Descending | Select-Object -First 25 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" }
"--- logs tail ---"
foreach($f in @('C:\Windows\Temp\ace_stub.log','C:\Windows\Temp\archhook.log')){ if(Test-Path $f){ "== $f"; Get-Content $f -Tail 4 } }
