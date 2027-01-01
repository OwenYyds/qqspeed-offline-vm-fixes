$ErrorActionPreference='Continue'
$src='\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v74lo.dll'
$stage='C:\Windows\Temp\archhook_v74.dll'
try { Copy-Item -LiteralPath $src -Destination $stage -Force; 'staged ' + (Get-FileHash $stage -Algorithm SHA256).Hash } catch { 'stage fail: ' + $_.Exception.Message }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp still running pid=$($_.Id)" }
'=== staged ==='
