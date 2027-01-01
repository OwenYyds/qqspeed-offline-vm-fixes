"--- fltmc instances ---"
& fltmc.exe instances -f PROCMON26 2>&1 | Out-String
"--- fltmc volumes ---"
& fltmc.exe volumes 2>&1 | Out-String
"--- reg query ---"
& reg.exe query 'HKLM\SYSTEM\CurrentControlSet\Services\PROCMON26' /s 2>&1 | Out-String
"--- reg query Control ---"
& reg.exe query 'HKLM\SYSTEM\CurrentControlSet\Control\Class' /f 'PROCMON' /k 2>&1 | Out-String
"--- driverquery ---"
& driverquery.exe /v /fo csv 2>&1 | Select-String -Pattern 'PROCMON|Procmon' | Out-String
"--- procmon files anywhere likely ---"
Get-ChildItem 'C:\Windows\System32\drivers','C:\Windows\System32','C:\Windows\Temp','C:\Users\owen\AppData\Local\Temp' -Filter '*PROCMON*' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 20 | ForEach-Object { "$($_.FullName) size=$($_.Length)" }
