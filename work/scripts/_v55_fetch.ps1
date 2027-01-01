Copy-Item -LiteralPath 'C:\Windows\Temp\game_plain.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_game_plain_v55.log' -Force
Copy-Item -LiteralPath 'C:\Windows\Temp\archhook.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_archhook_v55.log' -Force
'copied ' + (Get-Date -Format 'HH:mm:ss')
