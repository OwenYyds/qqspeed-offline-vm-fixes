$p=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ "NO GameApp"; exit }
foreach($t in $p.Threads | Where-Object { $_.WaitReason -eq 'Suspended' }){
  $sa=''; try { $sa=$t.StartAddress } catch {}
  "tid=$($t.Id) start=$($t.StartTime.ToString('HH:mm:ss.fff')) state=$($t.ThreadState) wait=$($t.WaitReason) startaddr=$sa prio=$($t.CurrentPriority)"
}
"total threads=$($p.Threads.Count)"
