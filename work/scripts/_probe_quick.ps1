$ErrorActionPreference='Continue'
try {
  Get-Process | Where-Object { $_.ProcessName -match '点我|GameApp' } | ForEach-Object { "proc={0} pid={1}" -f $_.ProcessName,$_.Id }
} catch { "procErr: " + $_.Exception.Message }
try {
  $c = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object LocalPort -eq 27015
  "listen27015=" + ($c | ForEach-Object { $_.OwningProcess }) -join ','
} catch { "listenErr: " + $_.Exception.Message }
Write-Output "=== done"
