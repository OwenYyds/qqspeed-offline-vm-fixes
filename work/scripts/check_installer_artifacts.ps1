'=== services ==='
Get-Service -Name 'MySQL*' -ErrorAction SilentlyContinue | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String
'=== dirs ==='
foreach ($p in @('C:\Program Files\MySQL','C:\ProgramData\MySQL','C:\ProgramData\QQSpeedDbInstaller','C:\ProgramData\QQSpeed','C:\Games\QQSpeed\服务器\logs','C:\Games\QQSpeed\服务器\_mysql_install')) { "$p : $(Test-Path -LiteralPath $p)" }
'=== Program Files MySQL tree (depth 2) ==='
Get-ChildItem 'C:\Program Files\MySQL' -Depth 1 -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize | Out-String -Width 200
'=== ProgramData MySQL tree ==='
Get-ChildItem 'C:\ProgramData\MySQL' -Depth 1 -ErrorAction SilentlyContinue | Select-Object FullName,Length | Format-Table -AutoSize | Out-String -Width 200
'=== server dir recent ==='
Get-ChildItem 'C:\Games\QQSpeed\服务器' -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 12 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
'=== owen temp recent ==='
Get-ChildItem 'C:\Users\owen\AppData\Local\Temp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 15 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
'=== Windows Temp recent ==='
Get-ChildItem 'C:\Windows\Temp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 10 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
'=== event log app errors last 10 min ==='
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-12)} -ErrorAction SilentlyContinue | Where-Object { $_.LevelDisplayName -in @('Error','Warning') } | Select-Object -First 8 TimeCreated,ProviderName,Id,@{n='Msg';e={$_.Message.Substring(0,[Math]::Min(300,$_.Message.Length))}} | Format-List | Out-String -Width 200
'=== task info ==='
Get-ScheduledTaskInfo -TaskName 'agent_dbg_manual1' | Select-Object LastRunTime,LastTaskResult,NextRunTime | Format-List | Out-String
