$k='HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\GameApp.exe'
New-Item -Path $k -Force | Out-Null
New-ItemProperty -Path $k -Name DumpFolder -Value 'C:\Games\QQSpeed\dumps' -PropertyType ExpandString -Force | Out-Null
New-ItemProperty -Path $k -Name DumpType -Value 2 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $k -Name DumpCount -Value 5 -PropertyType DWord -Force | Out-Null
"LocalDumps configured:"
Get-ItemProperty -Path $k | Select-Object DumpFolder,DumpType,DumpCount | Format-List
Get-ChildItem 'C:\Games\QQSpeed\dumps' -ErrorAction SilentlyContinue | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
