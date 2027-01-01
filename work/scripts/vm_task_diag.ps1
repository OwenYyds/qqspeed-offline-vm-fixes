$ErrorActionPreference='Continue'
'--- task info ---'
schtasks /query /tn agent_task_run /v /fo list 2>&1 | Select-String -Pattern 'Last Run Time|Last Result|Status|Task To Run|Run As User|Logon Mode' | ForEach-Object { $_.Line }
'--- agent files ---'
Get-ChildItem 'C:\Windows\Temp\agent_*.txt','C:\Windows\Temp\agent_task.ps1' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
'--- ps procs ---'
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ForEach-Object { "pid=$($_.ProcessId) $($_.CommandLine)" }
'--- launcher procs ---'
Get-CimInstance Win32_Process | Where-Object { $_.Name -like '*.exe' -and $_.CommandLine -like '*QQ*' } | ForEach-Object { "pid=$($_.ProcessId) name=$($_.Name)" }
