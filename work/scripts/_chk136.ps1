Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) start=$($_.StartTime) mem=$($_.WorkingSet64) mainwnd=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)] resp=$($_.Responding)" }
Get-ChildItem C:\Windows\Temp -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe'" | ForEach-Object { "cmd: $($_.CommandLine)" }
