$logdir='C:\Games\QQSpeed\服务器\bin\logs'
Get-ChildItem $logdir -Filter '*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 5 FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String
$f=Get-ChildItem $logdir -Filter '*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$fs=[IO.FileStream]::new($f.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$sr=[IO.StreamReader]::new($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
"lines=$($lines.Count)"
$lines | Select-Object -Last 60
