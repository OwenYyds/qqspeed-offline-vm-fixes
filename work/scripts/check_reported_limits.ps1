$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
Get-CimInstance Win32_Process | Where-Object { $_.ProcessId -eq 1772 -or $_.Name -like '*服务器*' -or $_.Name -eq 'GameApp.exe' } | ForEach-Object { "proc pid=$($_.ProcessId) name=$($_.Name) exe=$($_.ExecutablePath) cmd=$($_.CommandLine)" }
$root='C:\Games\QQSpeed\QQ飞车单机版'
foreach($d in @($root,(Join-Path $root '服务器'),(Join-Path $root 'server'))){ if(Test-Path -LiteralPath $d){ "--- $d"; Get-ChildItem -LiteralPath $d -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 25 | ForEach-Object { "{0} {1} {2}" -f $_.LastWriteTime.ToString('MM-dd HH:mm:ss'),$_.Length,$_.Name } } }
