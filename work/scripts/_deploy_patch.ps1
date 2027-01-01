$ErrorActionPreference='Continue'
$src='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\offline_server_patched.exe'
$dst='C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
try {
  $bak=$dst+'.orig'
  'exists bak=' + (Test-Path -LiteralPath $bak)
  if(-not (Test-Path -LiteralPath $bak)){ Copy-Item -LiteralPath $dst -Destination $bak -Force; 'backup-taken' }
  try {
    Copy-Item -LiteralPath $src -Destination $dst -Force -ErrorAction Stop
    'copy-ok'
  } catch {
    'copy-fail: ' + $_.Exception.Message
  }
  'sz=' + (Get-Item -LiteralPath $dst).Length
  'h=' + (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
} catch { 'ERR: ' + $_.Exception.Message }
