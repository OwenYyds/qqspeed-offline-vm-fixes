$ErrorActionPreference='Continue'
"files:"
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin' -File -Force | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
"cwd of server p10296:"
try { (Get-Process -Id 10296).Path } catch { $_.Exception.Message }
