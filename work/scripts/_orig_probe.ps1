$ErrorActionPreference='Continue'
$lines=@()
$lines += '== orig dll sha256 =='
try { $lines += (Get-FileHash 'C:\Games\QQSpeed\backup\libtcmalloc_minimal.dll.orig' -Algorithm SHA256).Hash } catch { $lines += $_.Exception.Message }
$lines += '== orig server sha256 =='
try { $lines += (Get-FileHash 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe.orig' -Algorithm SHA256).Hash } catch { $lines += $_.Exception.Message }
$lines += '== current server sha256 =='
try { $lines += (Get-FileHash 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe' -Algorithm SHA256).Hash } catch { $lines += $_.Exception.Message }
$lines += '== client root recent files (since 2026-12-26 00:00) =='
try {
  Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt [datetime]'2026-12-26 00:00' } | Sort-Object LastWriteTime | ForEach-Object { $lines += ("{0} {1} {2}" -f $_.LastWriteTime.ToString('MM-dd HH:mm:ss'), $_.Length, $_.FullName) }
} catch { $lines += $_.Exception.Message }
$lines += '== server bin recent files =='
try {
  Get-ChildItem 'C:\Games\QQSpeed\服务器' -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt [datetime]'2026-12-26 00:00' -and $_.FullName -notmatch '\\Logs\\' } | Sort-Object LastWriteTime | ForEach-Object { $lines += ("{0} {1} {2}" -f $_.LastWriteTime.ToString('MM-dd HH:mm:ss'), $_.Length, $_.FullName) }
} catch { $lines += $_.Exception.Message }
$lines | Out-File -Encoding UTF8 'C:\Windows\Temp\orig_probe.txt'
Copy-Item 'C:\Windows\Temp\orig_probe.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\orig_probe.txt' -Force
