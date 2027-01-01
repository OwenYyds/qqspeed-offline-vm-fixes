$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(!$g){ "no GameApp"; exit }
"GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) cpu=$($g.TotalProcessorTime.TotalSeconds) responding=$($g.Responding)"
$t1=@{}; foreach($t in $g.Threads){ $t1[$t.Id]=$t.TotalProcessorTime.TotalSeconds }
Start-Sleep -Seconds 1
$g.Refresh()
$rows=@()
foreach($t in $g.Threads){ $prev=0.0; if($t1.ContainsKey($t.Id)){ $prev=$t1[$t.Id] }; $d=$t.TotalProcessorTime.TotalSeconds-$prev; $rows+=[pscustomobject]@{tid=$t.Id; delta=[math]::Round($d,3); total=[math]::Round($t.TotalProcessorTime.TotalSeconds,2); state=$t.ThreadState; wait=$t.WaitReason; start=$t.StartTime.ToString('HH:mm:ss.fff')} }
$rows | Sort-Object delta -Descending | Select-Object -First 15 | ForEach-Object { "tid=$($_.tid) delta=$($_.delta) total=$($_.total) state=$($_.state) wait=$($_.wait) start=$($_.start)" }
