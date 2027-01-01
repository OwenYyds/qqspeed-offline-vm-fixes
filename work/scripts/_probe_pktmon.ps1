$p=Get-Command pktmon -ErrorAction SilentlyContinue
if($p){ Write-Output ("pktmon=" + $p.Source); (pktmon list 2>&1 | Select-Object -First 25) -join "`n" } else { Write-Output "no pktmon" }
