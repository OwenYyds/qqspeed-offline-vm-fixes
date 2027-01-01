[Console]::OutputEncoding=[Text.Encoding]::UTF8
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$f = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime | Select-Object -Last 1
Write-Output ("=== " + $f.Name + " size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss'))
$fs=[IO.File]::Open($f.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$ms=New-Object IO.MemoryStream
$fs.CopyTo($ms); $fs.Close()
$bytes=$ms.ToArray()
$gbk=[Text.Encoding]::GetEncoding(936)
$txt=$gbk.GetString($bytes)
$lines=$txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -Last 100 | ForEach-Object { Write-Output $_ }
Write-Output "=== process"
Get-Process -Name 'offline_server','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ($_.Id.ToString() + " " + $_.ProcessName + " " + $_.StartTime.ToString('HH:mm:ss')) }
