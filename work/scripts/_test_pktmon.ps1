& pktmon stop *> $null
Remove-Item C:\Windows\Temp\pkt.etl -ErrorAction SilentlyContinue
& pktmon start --capture --comp all --pkt-size 0 --file-name C:\Windows\Temp\pkt.etl 2>&1 | Select-Object -Last 2
Start-Sleep -Milliseconds 500
try{ $c=New-Object Net.Sockets.TcpClient; $c.Connect('127.0.0.1',27015); $s=$c.GetStream(); $b=[Text.Encoding]::ASCII.GetBytes('HELLO-PKTMON-TEST'); $s.Write($b,0,$b.Length); $s.Flush(); Start-Sleep -Milliseconds 300; $c.Close() }catch{ Write-Output ("err " + $_.Exception.Message) }
Start-Sleep -Milliseconds 500
& pktmon stop 2>&1 | Select-Object -Last 2
& pktmon format C:\Windows\Temp\pkt.etl -o C:\Windows\Temp\pkt.txt 2>&1 | Select-Object -Last 2
$f=Get-Item C:\Windows\Temp\pkt.txt -ErrorAction SilentlyContinue
if($f){ Write-Output ("txt size=" + $f.Length); $t=Get-Content C:\Windows\Temp\pkt.txt -TotalCount 400; $hit=$t | Select-String -Pattern '127.0.0.1' | Select-Object -First 6; $hit | ForEach-Object { Write-Output ("HIT " + $_.Line.Substring(0,[Math]::Min(200,$_.Line.Length))) } }
