$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $g) { "no GameApp"; exit }
"GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) cpu=$($g.TotalProcessorTime.TotalSeconds) responding=$($g.Responding) title=[$($g.MainWindowTitle)]"
$g.Threads | Sort-Object TotalProcessorTime -Descending | Select-Object -First 12 | ForEach-Object { "tid=$($_.Id) state=$($_.ThreadState) wait=$($_.WaitReason) cpu=$($_.TotalProcessorTime.TotalSeconds) start=$($_.StartTime.ToString('HH:mm:ss'))" }
"--- game_plain tail 40 ---"
if (Test-Path 'C:\Windows\Temp\game_plain.log') { Get-Content 'C:\Windows\Temp\game_plain.log' -Tail 40 }
