$ErrorActionPreference='Continue'
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
'before sha=' + (Get-FileHash $dst -Algorithm SHA256).Hash
try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v65.dll',$dst,$true); 'copied v65' } catch { 'copy fail: ' + $_.Exception.Message }
'after sha=' + (Get-FileHash $dst -Algorithm SHA256).Hash
'=== v65 test launch ==='
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 22
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]" }
'=== end ==='
