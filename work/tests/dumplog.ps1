$base='C:\Games\QQSpeed\QQ飞车单机版\Logs'
$f = Get-ChildItem -LiteralPath $base -Filter '*dreamland.log' | Sort LastWriteTime -Desc | Select -First 1
"file=$($f.Name) size=$($f.Length)"
$b=[IO.File]::ReadAllBytes($f.FullName)
"head: " + [BitConverter]::ToString($b[0..63])
$n=[Math]::Min(120000,$b.Length)
"tail: " + [BitConverter]::ToString($b[($b.Length-64)..($b.Length-1)])
# try gzip/zlib magic
"magic offset 0: " + [BitConverter]::ToString($b[0..3])
