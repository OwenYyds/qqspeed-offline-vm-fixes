$ErrorActionPreference='Continue'
$p=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ "NO GameApp"; exit }
"pid=$($p.Id) cpu=$($p.CPU) wsMB=$([int]($p.WorkingSet64/1MB)) threads=$($p.Threads.Count) now=$(Get-Date -Format 'HH:mm:ss.fff')"
$p.Threads | Sort-Object Id | ForEach-Object {
  $st=''; try { $st=$_.StartTime.ToString('HH:mm:ss.fff') } catch {}
  $cpu=''; try { $cpu=$_.TotalProcessorTime.TotalSeconds.ToString('0.00') } catch {}
  "tid=$($_.Id) start=$st cpu=$cpu state=$($_.ThreadState) wait=$($_.WaitReason) prio=$($_.CurrentPriority)"
}
