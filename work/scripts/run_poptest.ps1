$p = Start-Process -FilePath 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\poptest.exe' -PassThru
"poptest pid=$($p.Id)"
Start-Sleep -Seconds 4
Get-Process -Name poptest -ErrorAction SilentlyContinue | Select-Object Id,Responding,MainWindowTitle | Format-Table -AutoSize | Out-String
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Application Popup'; StartTime=(Get-Date).AddMinutes(-1)} -ErrorAction SilentlyContinue | ForEach-Object { "POPUP " + $_.TimeCreated + ' ' + $_.Message }
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
