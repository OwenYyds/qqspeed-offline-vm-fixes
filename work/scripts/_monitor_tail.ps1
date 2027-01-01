$p='C:\Games\QQSpeed\QQ飞车单机版\monitor.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"; "total=$($lines.Count) mtime=$((Get-Item $p).LastWriteTime.ToString('HH:mm:ss'))"
$lines | Select-Object -Last 25
