Write-Output "=== parent 2980 ==="
Get-CimInstance Win32_Process -Filter "ProcessId=2980" | Select-Object ProcessId,Name,CommandLine | Format-List | Out-String | Write-Output
Write-Output "=== services mysql ==="
Get-Service | Where-Object { $_.Name -match 'mysql' -or $_.DisplayName -match 'mysql' } | Select-Object Name,Status,DisplayName | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== GameApp main windows ==="
Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object Id,MainWindowHandle,MainWindowTitle,Responding | Format-Table -AutoSize | Out-String | Write-Output
Write-Output "=== loopback firewall test ==="
$l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 29999)
$l.Start()
try {
  $r = New-NetFirewallRule -DisplayName 'ZZLoopbackTestBlock' -Direction Inbound -Action Block -RemoteAddress 127.0.0.1 -Profile Any
  try {
    $c = New-Object System.Net.Sockets.TcpClient
    $iar = $c.BeginConnect('127.0.0.1', 29999, $null, $null)
    $ok = $iar.AsyncWaitHandle.WaitOne(1500)
    if ($ok) { $c.EndConnect($iar); Write-Output "CONNECT_OK (firewall did NOT block loopback)" } else { Write-Output "CONNECT_TIMEOUT (firewall blocked loopback)" }
    $c.Close()
  } finally { Remove-NetFirewallRule -DisplayName 'ZZLoopbackTestBlock' -ErrorAction SilentlyContinue }
} finally { $l.Stop() }
