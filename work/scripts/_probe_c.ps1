$ErrorActionPreference='Continue'
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin' -Directory | Select-Object Name | Out-String
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin' -File | Where-Object { $_.Extension -in '.exe','.bat','.cmd','.ini','.yml' } | Select-Object Name,Length | Out-String
