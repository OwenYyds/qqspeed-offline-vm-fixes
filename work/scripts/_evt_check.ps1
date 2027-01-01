$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001} -MaxEvents 6 -ErrorAction SilentlyContinue
foreach ($e in $ev) { $m = ($e.Message -replace "`r?`n",' '); if ($m.Length -gt 300) { $m = $m.Substring(0,300) }; "$($e.TimeCreated.ToString('HH:mm:ss')) id=$($e.Id) $m" }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" }
if (-not (Get-Process -Name GameApp -ErrorAction SilentlyContinue)) { 'GameApp NOT running' }
