$ErrorActionPreference='Continue'
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
Get-Process GameApp,QQSpeedMonitor,点这个* -ErrorAction SilentlyContinue | ForEach-Object { "proc $($_.Name) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) cpu=$($_.CPU) resp=$($_.Responding) hwnd=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
"--- archhook last 80 ---"
Get-Content 'C:\Windows\Temp\archhook.log' -ErrorAction SilentlyContinue | Select-Object -Last 80
"--- game_plain tail 30 ---"
Get-Content 'C:\Windows\Temp\game_plain.log' -ErrorAction SilentlyContinue | Select-Object -Last 30
"--- server log tail 12 ---"
$f=Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\logs\*_log.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($f){ "serverlog=$($f.Name) mtime=$($f.LastWriteTime.ToString('HH:mm:ss')) size=$($f.Length)"; Get-Content $f.FullName -Encoding Default -ErrorAction SilentlyContinue | Select-Object -Last 12 }
