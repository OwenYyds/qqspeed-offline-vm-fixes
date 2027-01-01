$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $g){ 'no GameApp'; exit }
"pid=$($g.Id) threads=$($g.Threads.Count) cpu=$([Math]::Round($g.TotalProcessorTime.TotalSeconds,2)) wsMB=$([int]($g.WorkingSet64/1MB)) responding=$($g.Responding) title=[$($g.MainWindowTitle)]"
$g.Threads | Sort-Object TotalProcessorTime -Descending | Select-Object -First 14 | ForEach-Object { "tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) cpu=$([Math]::Round($_.TotalProcessorTime.TotalSeconds,2)) start=$($_.StartTime.ToString('HH:mm:ss.fff'))" }
