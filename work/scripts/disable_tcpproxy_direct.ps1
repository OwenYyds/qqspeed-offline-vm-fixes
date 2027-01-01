$ErrorActionPreference='Stop'
$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$cfg='C:\Windows\Temp\archhook.cfg'
$out='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence'
if(Test-Path $cfg){ Copy-Item $cfg (Join-Path $out 'archhook_cfg_before_direct.txt') -Force; $raw=Get-Content -Raw -LiteralPath $cfg; $new=[regex]::Replace($raw,'redirect_port\s*=\s*\d+','redirect_port=27015'); if($new -notmatch 'redirect_port\s*='){$new += "`r`nredirect_port=27015"}; [IO.File]::WriteAllText($cfg,$new,(New-Object Text.UTF8Encoding($false))); 'cfg rewritten:'; Get-Content $cfg }
$tc=Get-Process -Name tcpproxy -ErrorAction SilentlyContinue
if($tc){$tc | ForEach-Object { "stopping legacy tcpproxy pid=$($_.Id)"; Stop-Process -Id $_.Id -Force }; Start-Sleep -Seconds 1 } else {'no tcpproxy process'}
'--- listeners now ---'; Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object {$_.LocalPort -in 27015,27016,27025} | ForEach-Object { "$($_.LocalAddress):$($_.LocalPort) pid=$($_.OwningProcess)" }
'--- GameApp/proxy procs ---'; Get-Process -Name GameApp,tcpproxy -ErrorAction SilentlyContinue | ForEach-Object { "$($_.ProcessName) pid=$($_.Id)" }
