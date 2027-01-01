Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 4 | ForEach-Object { $_.TimeCreated.ToString('MM-dd HH:mm:ss') + ' | ' + (($_.Message -replace "`r?`n",' ').Substring(0,200)) }
'---'
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1001} -MaxEvents 2 | ForEach-Object { $_.TimeCreated.ToString('MM-dd HH:mm:ss') + ' | ' + (($_.Message -replace "`r?`n",' ').Substring(0,160)) }
