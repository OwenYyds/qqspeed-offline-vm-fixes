$ErrorActionPreference='Continue'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$launcher = Join-Path $gameDir '点这个 别乱点.exe'
"=== precheck ==="
"registry SYS:"
Get-ItemProperty -Path 'HKCU:\Software\Tencent\QQ飞车\SYS' -ErrorAction SilentlyContinue | Select-Object path,setup | Format-List | Out-String
"DirSvrInfo1.ini:"
Get-ChildItem -LiteralPath $gameDir -Filter 'DirSvrInfo1.ini' -Recurse -ErrorAction SilentlyContinue | ForEach-Object { "--- $($_.FullName)"; Get-Content -LiteralPath $_.FullName -Encoding Default -ErrorAction SilentlyContinue | Select-Object -First 30 | Out-String }
"launcher exists: " + (Test-Path -LiteralPath $launcher)
"GameApp paths: " + ((Get-ChildItem -LiteralPath $gameDir -Filter 'GameApp.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName) -join ' ; ')
"existing procs:"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2}" -f $_.ProcessId,$_.ParentProcessId,$_.Name }
"=== launching ==="
$p = Start-Process -FilePath $launcher -WorkingDirectory $gameDir -PassThru
"launcher pid=" + $p.Id + " at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 8
"--- procs after 8s ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2}" -f $_.ProcessId,$_.ParentProcessId,$_.Name }
Start-Sleep -Seconds 14
"--- procs after 22s ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点我启动服务器|点这个 别乱点|QQSpeedMonitor|QQSpeedCef|QQSpeedChat' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"--- windows ---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object Id,ProcessName,MainWindowTitle | Format-Table -AutoSize | Out-String
