Get-NetFirewallRule -Action Block -ErrorAction SilentlyContinue | ForEach-Object {
  $af = $_ | Get-NetFirewallAddressFilter
  $pf = $_ | Get-NetFirewallPortFilter
  if(($af.RemoteAddress -contains '127.0.0.1') -or ($pf.LocalPort -contains '27015') -or ($pf.RemotePort -contains '27015') -or ($af.LocalAddress -contains '127.0.0.1')){
    Write-Output ("MATCH rule={0} dir={1} enabled={2} local={3} remote={4} lport={5} rport={6} proto={7}" -f $_.DisplayName,$_.Direction,$_.Enabled,($af.LocalAddress -join ','),($af.RemoteAddress -join ','),($pf.LocalPort -join ','),($pf.RemotePort -join ','),($pf.Protocol -join ','))
  }
}
Write-Output '--- any rule with DisplayName containing 127 or name'
Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match '127|Speed|飞车|限制|Illegal' } | ForEach-Object { Write-Output ("RN {0} | {1} | {2} | {3}" -f $_.DisplayName,$_.Direction,$_.Action,$_.Enabled) }
Write-Output "=== done"
