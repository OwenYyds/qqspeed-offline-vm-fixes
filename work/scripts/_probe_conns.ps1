$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue
foreach($p in $g){ Write-Output ("GameApp pid=" + $p.Id + " ws=" + [int]($p.WorkingSet64/1MB) + " title=" + $p.MainWindowTitle) }
$s=Get-Process -Id 11472 -ErrorAction SilentlyContinue
if($s){ Write-Output ("srv pid=" + $s.Id + " title=" + $s.MainWindowTitle + " ws=" + [int]($s.WorkingSet64/1MB)) }
$c=Get-NetTCPConnection -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -eq 27015 -or $_.RemotePort -eq 27015 }
foreach($x in $c){ $pn=(Get-Process -Id $x.OwningProcess -ErrorAction SilentlyContinue).ProcessName; Write-Output ("{0}:{1} -> {2}:{3} {4} pid={5} {6}" -f $x.LocalAddress,$x.LocalPort,$x.RemoteAddress,$x.RemotePort,$x.State,$x.OwningProcess,$pn) }
