$ErrorActionPreference='Continue'
Write-Output "=== procs ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeedMonitor|powershell|点我|explorer' -or $_.ExecutablePath -like '*QQSpeed*' } | Select-Object ProcessId,Name,CreationDate | Sort-Object Name | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== listen ==="
netstat -ano | findstr ":27015" | Out-String | Write-Output
Write-Output "=== srv log ==="
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -Last 25 | ForEach-Object { Write-Output $_ }
