Write-Output ("now=" + (Get-Date).ToString('HH:mm:ss'))
Get-CimInstance Win32_Process | Where-Object { $_.Name -match '点我启动服务器' } | Select-Object ProcessId,ParentProcessId,CreationDate | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== listen ==="
Get-NetTCPConnection -State Listen -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
$log = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite')
$sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936))
$txt = $sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines = $txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -First 40 | ForEach-Object { Write-Output $_ }
Write-Output "=== firewall Speed ==="
Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | Select-Object DisplayName,Action,Direction | Format-Table | Out-String | Write-Output
