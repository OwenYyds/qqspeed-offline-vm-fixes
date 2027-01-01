$ErrorActionPreference='Stop'
$dir='C:\Games\QQSpeed\服务器\bin'
$exe=Join-Path $dir '点我启动服务器 别乱点.exe'
$bak=Join-Path $dir '点我启动服务器 别乱点.exe.bak-437'
$src='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\offline_server_437.exe'
Write-Output ("old hash " + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)
Write-Output ("src hash " + (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash)
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -eq $exe } | ForEach-Object { Write-Output ("stopping pid " + $_.ProcessId); Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $exe -Destination $bak -Force; Write-Output "backup created" } else { Write-Output "backup exists" }
Copy-Item -LiteralPath $src -Destination $exe -Force
Write-Output ("new hash " + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash)
$np=Start-Process -FilePath $exe -WorkingDirectory $dir -PassThru
Start-Sleep -Seconds 6
Write-Output ("started pid " + $np.Id + " exited=" + $np.HasExited)
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -eq $exe } | Select-Object ProcessId,CreationDate | Format-Table -AutoSize | Out-String | Write-Output
Get-NetTCPConnection -State Listen -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
