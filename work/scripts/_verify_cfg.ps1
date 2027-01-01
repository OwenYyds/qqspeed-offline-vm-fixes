$p='C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml'
$t=Get-Content $p -Encoding Default -Raw
$i=$t.IndexOf('tcpLimit'); "idx=$i"; if($i -ge 0){ $t.Substring($i,[Math]::Min(180,$t.Length-$i)) }
"mtime=$((Get-Item $p).LastWriteTime.ToString('MM-dd HH:mm:ss')) size=$((Get-Item $p).Length)"
