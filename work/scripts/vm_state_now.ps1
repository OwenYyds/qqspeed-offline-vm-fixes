$ErrorActionPreference='Continue'
Get-Process GameApp,QQSpeedMonitor,explorer,powershell -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -or $_.Name -eq 'GameApp' -or $_.Name -eq 'QQSpeedMonitor' } | ForEach-Object { "{0} pid={1} ws={2}MB title=[{3}] start={4}" -f $_.Name,$_.Id,[math]::Round($_.WorkingSet64/1MB),$_.MainWindowTitle,$_.StartTime }
'--- plain log tail ---'
$f='C:\Windows\Temp\game_plain.log'
if(Test-Path $f){ $it=Get-Item $f; "size=$($it.Length) mtime=$($it.LastWriteTime)"; $lines=[IO.File]::ReadAllLines($f,[Text.Encoding]::GetEncoding(936)); "lines=$($lines.Count)"; $lines | Select-Object -Last 12 | ForEach-Object { $_.Substring(0,[Math]::Min(180,$_.Length)) } }
