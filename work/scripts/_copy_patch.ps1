$ErrorActionPreference='Stop'
$src='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\offline_server_patched.exe'
$dst='C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
$bak='C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe.orig'
if(!(Test-Path -LiteralPath $bak)){ Copy-Item -LiteralPath $dst -Destination $bak -Force }
Copy-Item -LiteralPath $src -Destination $dst -Force
Copy-Item -LiteralPath $src -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\offline_server.exe' -Force
Write-Output ("copied size="+(Get-Item -LiteralPath $dst).Length)
Write-Output ("hash="+(Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash)
Write-Output "=== done"
