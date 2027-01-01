$ErrorActionPreference='Continue'
& cmd /c 'wmic logicaldisk get name,drivetype,volumename' 2>&1 | Out-String
& cmd /c 'dir /b C:\Games\QQSpeed\服务器' 2>&1 | Out-String
& cmd /c 'dir /b "C:\Games\QQSpeed\服务器\bin"' 2>&1 | Out-String
$root='C:\Games\QQSpeed'
Get-ChildItem -LiteralPath $root -ErrorAction SilentlyContinue | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
