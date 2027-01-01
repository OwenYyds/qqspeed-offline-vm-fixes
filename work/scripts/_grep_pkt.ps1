$t=Get-Content C:\Windows\Temp\pkt.txt
Write-Output ("total lines=" + $t.Count)
$h=$t | Select-String -Pattern '27015' | Select-Object -First 25
$h | ForEach-Object { Write-Output ("H| " + $_.Line.Substring(0,[Math]::Min(210,$_.Line.Length))) }
Write-Output ("27015 hits=" + ($t | Select-String -Pattern '27015').Count)
