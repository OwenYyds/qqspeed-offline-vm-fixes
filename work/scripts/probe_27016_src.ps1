$ErrorActionPreference='Continue'
Write-Output '=== firewall rule details ==='
Get-NetFirewallRule -DisplayName 'Speed127.0.0.1' | ForEach-Object {
  $af=$_ | Get-NetFirewallAddressFilter; $pf=$_ | Get-NetFirewallPortFilter; $apf=$_ | Get-NetFirewallApplicationFilter
  "{0} | {1} | Action={2} Dir={3} Enabled={4} Profile={5} | Remote={6} Local={7} | Proto={8} Port={9} | App={10}" -f $_.Name,$_.DisplayName,$_.Action,$_.Direction,$_.Enabled,$_.Profile,($af.RemoteAddress -join ','),($af.LocalAddress -join ','),$pf.Protocol,($pf.LocalPort -join ','),$apf.Program
}
Write-Output '=== connect test 27015/27016 ==='
foreach($p in 27015,27016){
  $c=New-Object System.Net.Sockets.TcpClient
  try { $ar=$c.BeginConnect('127.0.0.1',$p,$null,$null); $ok=$ar.AsyncWaitHandle.WaitOne(1500); if($ok -and $c.Connected){ Write-Output "connect $p OK local=$($c.Client.LocalEndPoint)" } else { Write-Output "connect $p FAIL ok=$ok" } } catch { Write-Output "connect $p EXC $($_.Exception.Message)" }
  try{$c.Close()}catch{}
}
Write-Output '=== poll established to 27016 (20s) ==='
$seen=@{}
$sw=[Diagnostics.Stopwatch]::StartNew()
while($sw.Elapsed.TotalSeconds -lt 20){
  $cs=Get-NetTCPConnection -RemotePort 27016 -ErrorAction SilentlyContinue | Where-Object { $_.State -ne 'TimeWait' }
  foreach($x in $cs){
    $key="$($x.State)|$($x.OwningProcess)|$($x.LocalPort)"
    if(-not $seen.ContainsKey($key)){
      $seen[$key]=1
      $pn=''; try{$pn=(Get-Process -Id $x.OwningProcess -ErrorAction SilentlyContinue).ProcessName}catch{}
      Write-Output ("{0:F2}s state={1} pid={2} proc={3} local={4} remote={5}" -f $sw.Elapsed.TotalSeconds,$x.State,$x.OwningProcess,$pn,$x.LocalPort,$x.RemotePort)
    }
  }
  Start-Sleep -Milliseconds 30
}
Write-Output '=== timewait count now ==='
$tw=Get-NetTCPConnection -RemotePort 27016 -ErrorAction SilentlyContinue | Group-Object State | ForEach-Object { "$($_.Name)=$($_.Count)" }
$tw -join ' '
Write-Output '=== established to 27015/27016 owners ==='
Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue | Where-Object { $_.RemotePort -in 27015,27016 } | ForEach-Object { $pn=''; try{$pn=(Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName}catch{}; "{0}:{1} -> {2}:{3} pid={4} {5}" -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.OwningProcess,$pn }
