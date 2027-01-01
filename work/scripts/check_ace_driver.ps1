"--- driver files ---"
Get-ChildItem 'C:\Windows\System32\drivers' -Filter '*ACE*' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.FullName) size=$($_.Length) mtime=$($_.LastWriteTime)" }
Get-ChildItem 'C:\Windows\System32\drivers' -Filter '*SGuard*' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.FullName) size=$($_.Length)" }
"--- services ACE ---"
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match 'ACE|AntiCheat|SGuard|TGuard' } | ForEach-Object { $p=Get-ItemProperty $_.PSPath; "$($_.PSChildName) ImagePath=[$($p.ImagePath)] Type=[$($p.Type)] Start=[$($p.Start)]" }
"--- system id26 last 5 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) $($_.Message -replace "`r?`n",' ')" }
"--- SCM events last 5 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Service Control Manager'; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) $($_.Message -replace "`r?`n",' ' | ForEach-Object { if($_.Length -gt 220){$_.Substring(0,220)}else{$_} })" }
"--- processes ---"
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|ACE|Helper|点这个|点我' } | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) title=[$($_.MainWindowTitle)]" }
"--- game dir AntiCheatExpert recent ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\AntiCheatExpert' -Recurse -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { "$($_.FullName.Replace('C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\AntiCheatExpert\','')) size=$($_.Length) mtime=$($_.LastWriteTime.ToString('HH:mm:ss'))" }
