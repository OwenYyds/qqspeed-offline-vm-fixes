Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) title=[$($_.MainWindowTitle)] start=$($_.StartTime.ToString('HH:mm:ss'))" }
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like '点这个*' } | ForEach-Object { "launcher pid=$($_.Id) title=[$($_.MainWindowTitle)]" }
"--- d3dcap tail ---"
if(Test-Path 'C:\Windows\Temp\d3dcap.log'){ Get-Content 'C:\Windows\Temp\d3dcap.log' | Select-Object -Last 12 }
"--- game_plain tail ---"
if(Test-Path 'C:\Windows\Temp\game_plain.log'){ Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 | Select-Object -Last 8 } else { 'no game_plain.log' }
"--- archhook term ---"
if(Test-Path 'C:\Windows\Temp\archhook.log'){ Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'NtTerminateProcess|RtlExitUserProcess|NtRaiseHardError' | Select-Object -Last 5 | ForEach-Object { $_.Line } }
