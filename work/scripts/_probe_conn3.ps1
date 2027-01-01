$ErrorActionPreference='Continue'
$al='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($al,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs); $fs.Seek(-8000000,[IO.SeekOrigin]::End)|Out-Null; $sr.ReadLine()|Out-Null; $tail=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$tail -split "`r?`n" | Where-Object {$_}
Write-Output ('total tail lines=' + $lines.Count)
Write-Output '--- CALL connect (last 30)'
$lines | Where-Object {$_ -match 'CALL connect|REDIRECT'} | Select-Object -Last 30 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
Write-Output '--- distinct callers tail'
$lines | Where-Object {$_ -match 'CALL (connect|send|recv|WSA)'} | ForEach-Object { if($_ -match 'CALL (\w+) caller=([^ ]+)'){ $matches[1]+' '+$matches[2] } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object { '{0,6} {1}' -f $_.Count,$_.Name }
Write-Output '--- newest game logs'
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -Include '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { '{0} {1} {2:HH:mm:ss} {3}' -f $_.Name,$_.Length,$_.LastWriteTime,$_.DirectoryName }
