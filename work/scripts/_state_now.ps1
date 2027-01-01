$ErrorActionPreference='SilentlyContinue'
Get-Process GameApp,mysqld | Select-Object Id,ProcessName,StartTime | Format-Table -AutoSize | Out-String
Get-Process | Where-Object { $_.ProcessName -like '*点我*' -or $_.ProcessName -like '*服务器*' } | Select-Object Id,ProcessName,StartTime | Format-Table -AutoSize | Out-String
$logdir='C:\Games\QQSpeed\服务器\bin\Logs'
Get-ChildItem -LiteralPath $logdir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 3 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
(Get-Date).ToString('HH:mm:ss')
