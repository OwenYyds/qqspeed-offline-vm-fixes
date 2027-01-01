$p = Start-Process -FilePath 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\poptest2.exe' -WorkingDirectory 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests' -PassThru
"poptest2 pid=$($p.Id)"
Start-Sleep -Seconds 4
"poptest2 alive=" + [bool](Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Application Popup'; StartTime=(Get-Date).AddMinutes(-1)} -ErrorAction SilentlyContinue | ForEach-Object { "POPUP " + $_.TimeCreated + ' ' + $_.Message }
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -and $_.ProcessName -eq 'csrss' } | ForEach-Object { "csrss window title=[$($_.MainWindowTitle)]" }
