$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ("srvlog " + $log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime.ToString('HH:mm:ss'))
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -Last 30 | ForEach-Object { Write-Output ("S " + $_.Substring(0,[Math]::Min(190,$_.Length))) }
