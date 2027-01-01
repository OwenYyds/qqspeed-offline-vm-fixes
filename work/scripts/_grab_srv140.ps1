$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 2
foreach ($f in $lg) { "$($f.Name) $($f.Length) $($f.LastWriteTime.ToString('HH:mm:ss'))" }
$src = $lg[0].FullName
$fs = [IO.File]::Open($src,'Open','Read','ReadWrite')
$buf = New-Object byte[] ($fs.Length); $n = $fs.Read($buf,0,$buf.Length); $fs.Close()
[IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\srv140.bin', $buf[0..($n-1)])
"copied $n"
