$enc=[Text.Encoding]::GetEncoding(936)
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ("srvlog " + $log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime.ToString('HH:mm:ss') + " now=" + (Get-Date -Format 'HH:mm:ss'))
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"; Write-Output ("srv lines=" + $lines.Count)
$lines | Where-Object { $_ -match 'MsgID:437|MsgID:100|MsgID:90|MsgID:101' } | Select-Object -Last 10 | ForEach-Object { Write-Output ("S " + $_.Substring(0,[Math]::Min(190,$_.Length))) }
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$cl=$txt -split "`r?`n"; Write-Output ("client lines=" + $cl.Count)
$idx=($cl | Select-String -Pattern 'RequestGameServer MsgID:437' | Select-Object -Last 1).LineNumber
if($idx){ Write-Output ("ctx around 437 (line " + $idx + "):"); $cl[([Math]::Max(0,$idx-6))..([Math]::Min($cl.Count-1,$idx+12))] | ForEach-Object { Write-Output ("C " + $_.Substring(0,[Math]::Min(190,$_.Length))) } }
