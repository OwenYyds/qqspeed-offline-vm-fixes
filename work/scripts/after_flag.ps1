$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ "GameApp pid=$($g.Id) wsMB=$([math]::Round($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) cpu=$($g.CPU) resp=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
"--- d3dcap.log tail 40"
Get-Content C:\Windows\Temp\d3dcap.log -Tail 40 -Encoding UTF8
"--- FrameUpdate count"
$fu = Select-String -Path C:\Windows\Temp\archhook.log -Pattern 'CALL CGameMain::FrameUpdate' -Encoding UTF8 -ErrorAction SilentlyContinue
"count=$($fu.Count)"
$fu | Select-Object -Last 3 | ForEach-Object { $_.Line }
"--- caps"
Get-ChildItem C:\Windows\Temp\game_cap_*.bmp -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- game_plain tail"
if(Test-Path C:\Windows\Temp\game_plain.log){ Get-Content C:\Windows\Temp\game_plain.log -Tail 8 -Encoding UTF8 }
