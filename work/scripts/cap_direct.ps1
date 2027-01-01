& 'C:\Mac\Home\Downloads\PJs\TXtrash\work\scripts\cap_now.ps1'
Copy-Item 'C:\Windows\Temp\cap_pw.png' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\direct_cap_pw.png' -Force
Copy-Item 'C:\Windows\Temp\cap_scr.png' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\direct_cap_scr.png' -Force
'copied direct capture'
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
