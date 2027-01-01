$ErrorActionPreference='Continue'
Write-Output '--- before rules'
Get-NetFirewallRule -DisplayName 'Speed127.0.0.1' -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("RULE {0} {1}" -f $_.Name,$_.Enabled) }
Get-NetFirewallRule -DisplayName 'Speed127.0.0.1' -ErrorAction SilentlyContinue | Remove-NetFirewallRule -ErrorAction SilentlyContinue
Write-Output '--- after rules'
$left = Get-NetFirewallRule -DisplayName 'Speed127.0.0.1' -ErrorAction SilentlyContinue
Write-Output ("left=" + @($left).Count)
Write-Output '--- test tcp'
try { $c = New-Object System.Net.Sockets.TcpClient; $c.Connect('127.0.0.1',27015); Write-Output ("connect 27015 ok="+$c.Connected); $c.Close() } catch { Write-Output ("connect 27015 fail: "+$_.Exception.Message) }
try { $c = New-Object System.Net.Sockets.TcpClient; $c.Connect('127.0.0.1',27016); Write-Output ("connect 27016 ok="+$c.Connected); $c.Close() } catch { Write-Output ("connect 27016 fail: "+$_.Exception.Message) }
Write-Output '--- http 27016'
try { $r = Invoke-WebRequest -Uri 'http://127.0.0.1:27016/' -UseBasicParsing -TimeoutSec 5; Write-Output ("http="+$r.StatusCode) } catch { Write-Output ("http fail: "+$_.Exception.Message) }
Write-Output "=== done"
