$ErrorActionPreference='SilentlyContinue'
Write-Output "=== launcher exe location ==="
Get-ChildItem -Path 'C:\Games\QQSpeed' -Recurse -File -Filter '*.exe' | Where-Object { $_.Name -match '点|启动|乱点|登录|launch' } | Select-Object FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 300
Write-Output "=== reg HKCU /f ==="
cmd /c "reg query HKCU /f 1223566602 /s" 2>&1 | Select-Object -First 30
Write-Output "=== reg HKLM /f ==="
cmd /c "reg query HKLM /f 1223566602 /s" 2>&1 | Select-Object -First 30
Write-Output "=== reg HKCU Tencent keys ==="
cmd /c "reg query HKCU\Software\Tencent /s" 2>&1 | Select-Object -First 120
Write-Output "=== findstr small files in C:\Games\QQSpeed ==="
cmd /c "for /f \"delims=\" %f in ('dir /s /b C:\Games\QQSpeed\*.ini C:\Games\QQSpeed\*.txt C:\Games\QQSpeed\*.cfg C:\Games\QQSpeed\*.dat C:\Games\QQSpeed\*.json C:\Games\QQSpeed\*.xml') do @findstr /m /c:1223566602 \"%f\" >nul && echo HIT %f" 2>&1 | Select-Object -First 40
Write-Output "=== findstr in C:\Users\owen (small) ==="
cmd /c "for /f \"delims=\" %f in ('dir /s /b C:\Users\owen\*.ini C:\Users\owen\*.txt C:\Users\owen\*.cfg C:\Users\owen\*.dat C:\Users\owen\*.json C:\Users\owen\*.xml C:\Users\owen\*.reg') do @findstr /m /c:1223566602 \"%f\" >nul && echo HIT %f" 2>&1 | Select-Object -First 40
Write-Output "=== done ==="
