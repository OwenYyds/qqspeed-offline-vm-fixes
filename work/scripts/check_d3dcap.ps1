Start-Sleep -Seconds 6
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
"--- d3dcap.log ---"
if (Test-Path 'C:\Windows\Temp\d3dcap.log') { Get-Content 'C:\Windows\Temp\d3dcap.log' | Select-Object -Last 25 } else { "no d3dcap.log" }
