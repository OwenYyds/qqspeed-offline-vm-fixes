$p='C:\Games\QQSpeed\服务器\bin\Logs\20261227004508_log.txt'
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
[IO.File]::WriteAllText('C:\Windows\Temp\srvlog_new_utf8.txt',$t,(New-Object Text.UTF8Encoding($false)))
Copy-Item 'C:\Windows\Temp\srvlog_new_utf8.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_new_utf8.txt' -Force
"lines=" + (($t -split "`r?`n").Count)
