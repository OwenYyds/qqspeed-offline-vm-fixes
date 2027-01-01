$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$p=Get-Process -Id 10296; $c=$p.CPU; Start-Sleep 3; $p.Refresh(); "server pid=$($p.Id) cpu1=$c cpu2=$($p.CPU) threads=$($p.Threads.Count) ws=$($p.WorkingSet64)"
$g=Get-Process GameApp -ErrorAction SilentlyContinue; if($g){"game pid=$($g.Id) cpu=$($g.CPU) ws=$($g.WorkingSet64) responding=$($g.Responding)"}
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object {"log $($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))"}
