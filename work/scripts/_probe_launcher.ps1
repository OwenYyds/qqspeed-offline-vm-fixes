$ErrorActionPreference='Continue'
function Q($label,$cmd){ "## $label"; try { & cmd /c $cmd 2>&1 | ForEach-Object { "" + $_ } } catch { "err: " + $_.Exception.Message } }
Q 'devices' 'wmic logicaldisk get name,drivetype,volumename'
Q 'localgames' 'dir /b C:\Games\QQSpeed'
Q 'qqdirs' 'dir /b C:\Games'
Q 'progs' 'dir /b C:\'
Q 'desktop' 'dir /b /s C:\Users\owen\Desktop\*.exe 2>nul & dir /b C:\Users\owen\Desktop 2>nul'
Q 'public' 'dir /b C:\Users\Public\Desktop 2>nul'
Q 'services' 'sc query type= service state= all | findstr /i speed'
