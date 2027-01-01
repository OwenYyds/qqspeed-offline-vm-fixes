$vdir = 'C:\Games\QQSpeed\vtest'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\kusp.exe' -Destination (Join-Path $vdir 'kusp.exe') -Force
& (Join-Path $vdir 'kusp.exe') 2>&1 | Out-String
