Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) start=$($_.StartTime.ToString('HH:mm:ss')) ws=$([int]($_.WorkingSet64/1MB))MB title=$($_.MainWindowTitle)" }
Get-Process | Where-Object { $_.MainWindowTitle -ne '' } | ForEach-Object { "WIN pid=$($_.Id) title=$($_.MainWindowTitle)" }
