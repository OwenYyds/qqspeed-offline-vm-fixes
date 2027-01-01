Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("proc " + $_.ProcessName + " pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB title=[" + $_.MainWindowTitle + "]") }
$srv = Get-CimInstance Win32_Process -Filter "Name='点我启动服务器 别乱点.exe'" -ErrorAction SilentlyContinue
if ($srv) { Write-Output ("srv pid=" + $srv.ProcessId + " path=" + $srv.ExecutablePath) } else { Write-Output "srv NOT RUNNING" }
$fi = Get-Item 'C:\Windows\Temp\game_plain.log' -ErrorAction SilentlyContinue
if ($fi) { Write-Output ("plain size=" + $fi.Length + " mtime=" + $fi.LastWriteTime.ToString('HH:mm:ss')) }
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ("srvlog " + $log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime.ToString('HH:mm:ss'))
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
($txt -split "`r?`n" | Select-Object -Last 8) | ForEach-Object { Write-Output ("  " + $_.Substring(0,[Math]::Min(180,$_.Length))) }
