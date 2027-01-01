$t=Get-Content C:\Windows\Temp\pkt.txt -TotalCount 70
$t | ForEach-Object { Write-Output ("P| " + $_.Substring(0,[Math]::Min(200,$_.Length))) }
