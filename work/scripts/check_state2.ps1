'=== task info ==='
$t = Get-ScheduledTask -TaskName 'agent_db_installer_headless_*' -ErrorAction SilentlyContinue
if ($t) { $t | ForEach-Object { $_.TaskName; $_.State; ($_ | Get-ScheduledTaskInfo | Select-Object LastRunTime,LastTaskResult,NextRunTime | Format-List | Out-String) } } else { 'no agent task' }
'=== processes (owen session) ==='
Get-Process | Where-Object { $_.SessionId -ne 0 } | Select-Object Id,ProcessName,SessionId,@{n='MemMB';e={[int]($_.WorkingSet64/1MB)}},StartTime | Sort-Object ProcessName | Format-Table -AutoSize | Out-String -Width 200
'=== recently modified dirs ==='
foreach ($p in @('C:\Games\QQSpeed','C:\ProgramData','C:\Users\owen\AppData\Local','C:\Users\owen\AppData\Roaming','C:\Windows\Temp')) {
  Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-4) } | Select-Object @{n='P';e={$_.FullName}},LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
}
