$ErrorActionPreference = "Continue"
$share = "\\Mac\Home\Downloads\PJs\TXtrash"
$dll = "C:\Windows\Temp\d3dcap2.dll"
$inj = "C:\Windows\Temp\injector.exe"
Copy-Item -LiteralPath "$share\work\tests\d3dcap2.dll" -Destination $dll -Force
Copy-Item -LiteralPath "$share\work\tests\injector.exe" -Destination $inj -Force
Write-Output ("d3dcap2.dll " + (Get-Item $dll).Length + " " + (Get-FileHash $dll -Algorithm SHA256).Hash)
Remove-Item "C:\Windows\Temp\d3dcap.log" -ErrorAction SilentlyContinue
Remove-Item "C:\Windows\Temp\game_cap.bmp" -ErrorAction SilentlyContinue
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $g) { Write-Output "NO GameApp"; exit 1 }
Write-Output ("Injecting pid=" + $g.Id)
& $inj $g.Id $dll
Start-Sleep -Milliseconds 1500
Write-Output "--- d3dcap.log after inject ---"
if (Test-Path "C:\Windows\Temp\d3dcap.log") { Get-Content "C:\Windows\Temp\d3dcap.log" } else { Write-Output "no log" }
Set-Content -LiteralPath "C:\Windows\Temp\d3dcap_now.txt" -Value "1" -Encoding Ascii
Start-Sleep -Seconds 3
Write-Output "--- d3dcap.log after trigger ---"
if (Test-Path "C:\Windows\Temp\d3dcap.log") { Get-Content "C:\Windows\Temp\d3dcap.log" }
if (Test-Path "C:\Windows\Temp\game_cap.bmp") { Write-Output ("game_cap.bmp " + (Get-Item "C:\Windows\Temp\game_cap.bmp").Length) } else { Write-Output "no game_cap.bmp" }
Copy-Item "C:\Windows\Temp\d3dcap.log" -Destination "$share\work\evidence\d3dcap.log" -Force -ErrorAction SilentlyContinue
Copy-Item "C:\Windows\Temp\game_cap.bmp" -Destination "$share\work\evidence\game_cap.bmp" -Force -ErrorAction SilentlyContinue
