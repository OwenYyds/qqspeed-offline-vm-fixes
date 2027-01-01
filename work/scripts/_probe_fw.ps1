$rules = Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'Speed|TCP' } | Select-Object -First 30
foreach($r in $rules){ Write-Output ("RULE {0} | dir={1} | action={2} | enabled={3}" -f $r.DisplayName,$r.Direction,$r.Action,$r.Enabled) }
Write-Output '--- addr filters'
Get-NetFirewallAddressFilter | Where-Object { $_.LocalPort -contains '27015' } | Select-Object -First 10 | ForEach-Object { Write-Output ("AF localport={0} remote={1}" -f ($_.LocalPort -join ','),($_.RemoteAddress -join ',')) }
Write-Output '--- block rules all names sample'
Get-NetFirewallRule -Action Block -ErrorAction SilentlyContinue | Select-Object -First 15 | ForEach-Object { Write-Output ("BLOCK {0} | dir={1} | enabled={2}" -f $_.Name,$_.Direction,$_.Enabled) }
Write-Output "=== done"
