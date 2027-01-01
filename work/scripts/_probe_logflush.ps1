$p='C:\Games\QQSpeed\服务器\bin\Logs\20261227122050_log.txt'
$f=Get-Item -LiteralPath $p
Write-Output ("before size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss'))
try{ $c=New-Object Net.Sockets.TcpClient; $c.Connect('127.0.0.1',27015); Start-Sleep -Milliseconds 800; $c.Close() }catch{ Write-Output ("connect err " + $_.Exception.Message) }
Start-Sleep -Seconds 1
$f=Get-Item -LiteralPath $p
Write-Output ("after size=" + $f.Length + " mtime=" + $f.LastWriteTime.ToString('HH:mm:ss'))
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open($p,'Open','Read','ReadWrite'); $fs.Seek([Math]::Max(0,$fs.Length-600),'Begin')|Out-Null; $b=New-Object byte[] 600; $n=$fs.Read($b,0,600); $fs.Close()
$enc.GetString($b,0,$n) -split "`n" | Select-Object -Last 6 | ForEach-Object { Write-Output ("  " + $_.Trim()) }
