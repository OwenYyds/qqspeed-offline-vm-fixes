Start-Sleep -Seconds 15
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
"--- d3dcap.log ---"
if (Test-Path 'C:\Windows\Temp\d3dcap.log') { Get-Content 'C:\Windows\Temp\d3dcap.log' | Select-Object -Last 30 } else { "no d3dcap.log" }
"--- game_plain D3D/renderer lines ---"
if (Test-Path 'C:\Windows\Temp\game_plain.log') { Select-String -Path 'C:\Windows\Temp\game_plain.log' -Pattern 'D3D|Renderer|Render|CreateDevice|ThreadLoadUI|KartScene|LoadWithQQInfo' | Select-Object -Last 20 | ForEach-Object { $_.Line } } else { "no game_plain.log" }
"--- game_plain tail ---"
if (Test-Path 'C:\Windows\Temp\game_plain.log') { Get-Content 'C:\Windows\Temp\game_plain.log' -Tail 12 }
