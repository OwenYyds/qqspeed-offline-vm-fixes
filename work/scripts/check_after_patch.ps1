Start-Sleep -Seconds 3
"--- d3dcap tail ---"
Get-Content 'C:\Windows\Temp\d3dcap.log' | Select-Object -Last 12
"--- caps ---"
Get-ChildItem 'C:\Windows\Temp\game_cap*.bmp' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) cpu=$([Math]::Round($_.TotalProcessorTime.TotalSeconds,1)) wsMB=$([int]($_.WorkingSet64/1MB))" }
