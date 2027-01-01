$ErrorActionPreference='Continue'
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,State,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
$p=Get-Process -Id 11472 -ErrorAction SilentlyContinue
if($p){ Write-Output ("pid=11472 cpu=" + $p.CPU + " threads=" + $p.Threads.Count + " responding=" + $p.Responding) }
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
Write-Output $txt
Write-Output "=== GameApp conns ==="
Get-NetTCPConnection -OwningProcess 6352 -ErrorAction SilentlyContinue | Select-Object LocalPort,State,RemoteAddress,RemotePort | Format-Table -AutoSize | Out-String | Write-Output
