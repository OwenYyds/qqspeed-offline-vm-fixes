Start-Sleep -Seconds 20
"--- game_plain key lines ---"
if (Test-Path 'C:\Windows\Temp\game_plain.log') { Select-String -Path 'C:\Windows\Temp\game_plain.log' -Pattern 'ThreadLoadUI|KartScene|LoadWithQQInfo|BeginScene|SetRender|Present|InitRenderer|CreateRenderer' | Select-Object -Last 15 | ForEach-Object { $_.Line } }
"--- game_plain tail ---"
if (Test-Path 'C:\Windows\Temp\game_plain.log') { Get-Content 'C:\Windows\Temp\game_plain.log' -Tail 8 }
Set-Content -LiteralPath 'C:\Windows\Temp\d3dcap_now.txt' -Value '1' -Encoding Ascii
Start-Sleep -Seconds 4
"--- d3dcap.log tail ---"
Get-Content 'C:\Windows\Temp\d3dcap.log' -Tail 15
"--- caps ---"
Get-ChildItem 'C:\Windows\Temp\game_cap*.bmp' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length)" }
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" }
Copy-Item 'C:\Windows\Temp\d3dcap.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\d3dcap.log' -Force -ErrorAction SilentlyContinue
Get-ChildItem 'C:\Windows\Temp\game_cap*.bmp' -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\' + $_.Name) -Force -ErrorAction SilentlyContinue }
