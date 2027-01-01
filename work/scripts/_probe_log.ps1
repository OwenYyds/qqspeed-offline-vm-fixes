$ErrorActionPreference='Continue'
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$f = Get-ChildItem -LiteralPath $dir -Filter '*_log.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"file=$($f.Name) size=$($f.Length) mtime=$($f.LastWriteTime)"
$fs=[IO.File]::Open($f.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
"lines=$($lines.Count)"
"limitHits=" + @($lines | Where-Object { $_ -match '超过限制|毫秒内|指定时间' }).Count
($lines | Select-Object -Last 12) -join "`n"
