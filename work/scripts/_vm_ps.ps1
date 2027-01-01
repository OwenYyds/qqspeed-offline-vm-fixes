$ErrorActionPreference='Continue'
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'agent_task' } | Select-Object ProcessId,Name,CreationDate,CommandLine | Format-List | Out-String -Width 300
