$ErrorActionPreference='Continue'
Copy-Item -LiteralPath 'C:\Windows\Temp\ae_onresplogin2.luac' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\ae_onresplogin2.luac' -Force
'copied ' + (Get-Item 'C:\Windows\Temp\ae_onresplogin2.luac').Length
