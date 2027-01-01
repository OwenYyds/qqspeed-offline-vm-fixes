"--- scheduled tasks ---"
Get-ScheduledTask | Where-Object { $_.TaskName -match 'agent|QQ|Speed|server|mysql|Hook|game' -or $_.TaskPath -match 'QQ|Speed|agent' } | ForEach-Object { "$($_.TaskPath)$($_.TaskName) state=$($_.State) user=$($_.Principal.UserId) action=$(($_.Actions | ForEach-Object { $_.Execute + ' ' + $_.Arguments }) -join ' | ')" }
"--- processes ---"
Get-Process | Where-Object { $_.ProcessName -match 'mysql|GameApp|ACE|点这个|点我|server|DirSvr|QQ|python|Procmon' } | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) title=[$($_.MainWindowTitle)] path=$($_.Path)" }
"--- uptime ---"
(Get-CimInstance Win32_OperatingSystem).LastBootUpTime
