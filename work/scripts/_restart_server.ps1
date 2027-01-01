$ErrorActionPreference = 'Stop'
$exe = 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
$dir = 'C:\Games\QQSpeed\服务器\bin'
$procs = Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -eq $exe }
foreach ($p in $procs) {
  Write-Output ("stopping pid " + $p.ProcessId + " started " + $p.CreationDate)
  Stop-Process -Id $p.ProcessId -Force
}
Start-Sleep -Seconds 1
$np = Start-Process -FilePath $exe -WorkingDirectory $dir -PassThru
Write-Output ("started pid " + $np.Id)
Start-Sleep -Seconds 5
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -eq $exe } | Select-Object ProcessId,ParentProcessId,CreationDate | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== listen ==="
Get-NetTCPConnection -State Listen -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== newest log ==="
$log = Get-ChildItem -LiteralPath (Join-Path $dir 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs = [IO.File]::Open($log.FullName, 'Open', 'Read', 'ReadWrite')
$sr = New-Object IO.StreamReader($fs, [Text.Encoding]::GetEncoding(936))
$txt = $sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines = $txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -First 25 | ForEach-Object { Write-Output $_ }
