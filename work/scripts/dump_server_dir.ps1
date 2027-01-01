$src='C:\Games\QQSpeed\服务器\bin'
$dst='C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_server'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Write-Output '=== top-level ==='
Get-ChildItem $src | Sort-Object LastWriteTime -Descending | ForEach-Object { "{0}`t{1}`t{2:yyyy-MM-dd HH:mm:ss}`t{3}" -f $_.Mode,$_.Length,$_.LastWriteTime,$_.Name }
Write-Output '=== Config ==='
Get-ChildItem "$src\Config" -ErrorAction SilentlyContinue | ForEach-Object { "{0}`t{1}`t{2:yyyy-MM-dd HH:mm:ss}`t{3}" -f $_.Mode,$_.Length,$_.LastWriteTime,$_.Name }
Write-Output '=== Logs ==='
Get-ChildItem "$src\Logs" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 12 | ForEach-Object { "{0}`t{1}`t{2:yyyy-MM-dd HH:mm:ss}`t{3}" -f $_.Mode,$_.Length,$_.LastWriteTime,$_.Name }
$latest = Get-ChildItem "$src\Logs" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($latest){ Copy-Item $latest.FullName "$dst\latest_log.txt" -Force }
if(Test-Path "$src\Config\config.yml"){ Copy-Item "$src\Config\config.yml" "$dst\config.yml" -Force }
Get-ChildItem "$src\Config" -Filter *.yml -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName "$dst\$($_.Name)" -Force }
Write-Output 'copied'
