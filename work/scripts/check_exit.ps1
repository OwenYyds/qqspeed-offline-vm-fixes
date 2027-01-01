Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | Select-Object -First 3 | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + ' ' + $_.Message.Substring(0,[Math]::Min(500,$_.Message.Length)) }
"--- monitor ---"
if(Test-Path 'C:\Games\QQSpeed\QQ飞车单机版\monitor.log'){ Get-Content 'C:\Games\QQSpeed\QQ飞车单机版\monitor.log' -Encoding UTF8 | Select-Object -Last 5 }
"--- logs tail ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Logs' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') }
