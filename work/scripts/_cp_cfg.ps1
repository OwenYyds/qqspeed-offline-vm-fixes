$src='C:\Games\QQSpeed\服务器\bin\Config'
Get-ChildItem -LiteralPath $src -Force | ForEach-Object { $_.Name + ' ' + $_.Length }
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\srvcfg'
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item -LiteralPath (Join-Path $src 'config.yml') -Destination $dst -Force
Copy-Item -LiteralPath (Join-Path $src 'ASpeedConfig.yml') -Destination $dst -Force
