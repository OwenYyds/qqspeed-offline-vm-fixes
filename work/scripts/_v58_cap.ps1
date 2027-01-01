$ErrorActionPreference='Continue'
& 'C:\Mac\Home\Downloads\PJs\TXtrash\work\scripts\cap_now.ps1'
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_scr.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_v58_scr.png' -Force
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_pw.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_v58_pw.png' -Force
'copied'
