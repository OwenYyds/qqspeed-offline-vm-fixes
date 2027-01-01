$p='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\archhook.log'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$t -split "`r?`n"
"total=$($lines.Count) mtime=$((Get-Item $p).LastWriteTime.ToString('HH:mm:ss')) size=$((Get-Item $p).Length)"
$lines | Where-Object { $_ -match '\b5204\b' } | Select-Object -Last 25
"=== last 15 lines of file ==="
$lines | Select-Object -Last 15
