"--- services matching procmon ---"
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match 'procmon|PROCMON|pmc|Sysmon|PROCEXP' } | ForEach-Object { $p=Get-ItemProperty $_.PSPath; "$($_.PSChildName) ImagePath=$($p.ImagePath) Start=$($p.Start) Type=$($p.Type) Alt=$($p.Altitude)" }
"--- drivers ---"
& fltmc.exe filters 2>&1 | Out-String
"--- procmon keys ---"
Get-ChildItem 'HKCU:\Software\Sysinternals' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }
Get-ChildItem 'HKLM:\SOFTWARE\Sysinternals' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }
"--- processes ---"
Get-Process | Where-Object { $_.ProcessName -match 'Procmon|procmon|procexp|GameApp|ACE|点这个' } | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id)" }
"--- eventlog System 1001/2001? recent 15m ---"
Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddMinutes(-15)} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'Procmon|PROCMON' -or $_.ProviderName -match 'Service Control Manager' } | Select-Object -First 15 | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.ProviderName) :: $($_.Message -replace "`r?`n",' ' | ForEach-Object { if($_.Length -gt 140){$_.Substring(0,140)}else{$_} })" }
