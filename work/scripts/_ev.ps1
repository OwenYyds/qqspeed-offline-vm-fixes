$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 6 -ErrorAction SilentlyContinue
foreach ($e in $ev) { "TIME=$($e.TimeCreated.ToString('HH:mm:ss')) " + ($e.Message -replace "`r?`n",' ' | ForEach-Object { $_.Substring(0, [Math]::Min(400, $_.Length)) }) }
