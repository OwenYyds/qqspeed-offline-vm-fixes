$share="\\Mac\Home\Downloads\PJs\TXtrash"
Copy-Item 'C:\Windows\Temp\d3dcap.log' "$share\work\evidence\logs\d3dcap_5108.log" -Force
Copy-Item 'C:\Windows\Temp\archhook.log' "$share\work\evidence\logs\archhook_5108.log" -Force
Copy-Item 'C:\Windows\Temp\game_plain.log' "$share\work\evidence\logs\game_plain_5108.log" -Force
Write-Output "copied"
