$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$g='C:\Games\QQSpeed\QQ飞车单机版'; $d='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
foreach($n in @('client.ini','QQSpeedEntry.ini','DirSvrInfo1.ini')){ $p=Join-Path $g $n; if(Test-Path -LiteralPath $p){"--- $n"; Get-Content -LiteralPath $p -Raw} }
if(Test-Path 'C:\Windows\Temp\tcpproxy.log'){ Copy-Item 'C:\Windows\Temp\tcpproxy.log' (Join-Path $d 'tcpproxy_live.log') -Force; '--- proxy log tail'; Get-Content 'C:\Windows\Temp\tcpproxy.log' -Tail 50 }
"--- proxy listeners"; Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object {$_.LocalPort -in 27015,27016,27025} | ForEach-Object { "port=$($_.LocalPort) pid=$($_.OwningProcess)" }
