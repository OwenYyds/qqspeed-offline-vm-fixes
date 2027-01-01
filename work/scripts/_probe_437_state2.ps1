$ErrorActionPreference='Continue'
Write-Output "=== listen ==="
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,State,OwningProcess,RemoteAddress,RemotePort | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== srv log ==="
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -Last 40 | ForEach-Object { Write-Output $_ }
