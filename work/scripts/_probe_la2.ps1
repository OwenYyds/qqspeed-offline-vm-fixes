$ErrorActionPreference='Continue'
function Q($label,$cmd){ "## $label"; try { & cmd /c $cmd 2>&1 | ForEach-Object { "" + $_ } } catch { "err: " + $_.Exception.Message } }
Q 'tree' 'tasklist /fi "pid eq 2980" /fo list & tasklist /fi "pid eq 10296" /fo list'
Q 'parent' 'wmic process where processid=2980 get processid,parentprocessid,commandline,name /format:list 2>nul || powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter ProcessId=2980 | Select-Object ProcessId,ParentProcessId,Name,CommandLine | Format-List"'
Q 'services-state' 'sc query state= running | findstr /i "SERVICE_NAME" '
Q 'svcnames' 'sc query type= service state= all | findstr /i "QQ Speed Server"'
Q 'hil-service' 'sc query "SpeedServer" 2>nul'
Q 'proxycfg' 'reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" 2>nul | findstr /i "Proxy"'
Q 'svc-win' 'powershell -NoProfile -Command "Get-Service | Where-Object Name -match Speed | Format-Table Name,Status,DisplayName"'
