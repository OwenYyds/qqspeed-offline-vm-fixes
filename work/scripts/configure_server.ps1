$ErrorActionPreference='Stop'
$log='C:\Windows\Temp\configure_server.log'
function Log($m){ Add-Content -LiteralPath $log -Value $m -Encoding UTF8 }
Set-Content -LiteralPath $log -Value ("=== configure " + (Get-Date -Format 'HH:mm:ss') + " ===") -Encoding UTF8
$ini = 'C:\Games\QQSpeed\服务器\bin\mysql.ini'
if (-not (Test-Path -LiteralPath $ini)) { throw "mysql.ini not found" }
Copy-Item -LiteralPath $ini -Destination ($ini + '.bak-before-pool20') -Force
$c = Get-Content -LiteralPath $ini -Raw
$c2 = $c -replace 'poolsize=10','poolsize=20'
Set-Content -LiteralPath $ini -Value $c2 -Encoding ASCII
Log "mysql.ini updated:"
Log (Get-Content -LiteralPath $ini -Raw)
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$key = 'HKCU:\Software\Tencent\QQ飞车\SYS'
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name path -Value $gameDir
Set-ItemProperty -Path $key -Name setup -Value (Join-Path $gameDir 'QQSpeedLauncher.exe')
Log ("registry path=" + (Get-ItemProperty -Path $key).path)
Log ("registry setup=" + (Get-ItemProperty -Path $key).setup)
Log ("whoami=" + [Security.Principal.WindowsIdentity]::GetCurrent().Name + " elevated=" + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
Log "=== configure done ==="
Copy-Item -LiteralPath $log -Destination '\\Mac\TXtrash\work\logs\configure_server.log' -Force
