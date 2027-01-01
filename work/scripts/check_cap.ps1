Start-Sleep -Seconds 15
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) cpu=$([Math]::Round($_.TotalProcessorTime.TotalSeconds,1)) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
"--- d3dcap tail ---"
Get-Content 'C:\Windows\Temp\d3dcap.log' -ErrorAction SilentlyContinue | Select-Object -Last 25
"--- caps ---"
Get-ChildItem 'C:\Windows\Temp\game_cap*.bmp' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
"--- game_plain tail ---"
Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 10
