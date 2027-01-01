[Console]::OutputEncoding=[Text.Encoding]::UTF8
Write-Output "=== proc"
Get-Process -Name 'offline_server','GameApp','tcpproxy','QQSpeedChatBrowser' -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ($_.Id.ToString() + " " + $_.ProcessName + " start=" + $_.StartTime.ToString('HH:mm:ss') + " ws=" + [int]($_.WorkingSet64/1MB)) }
Write-Output "=== firewall Speed rules"
Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue | ForEach-Object { $f=$_ | Get-NetFirewallAddressFilter; Write-Output ($_.DisplayName + " " + $_.Action + " " + $_.Direction + " " + $_.Profile + " remote=" + ($f.RemoteAddress -join ',') + " enabled=" + $_.Enabled) }
Write-Output "=== conns 27015/27016"
Get-NetTCPConnection -LocalPort 27015,27016 -ErrorAction SilentlyContinue | Group-Object State,LocalPort | ForEach-Object { Write-Output ($_.Name + " count=" + $_.Count) }
Get-NetTCPConnection -LocalPort 27015 -ErrorAction SilentlyContinue | Where-Object {$_.State -eq 'Established'} | ForEach-Object { $p=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue; Write-Output ("EST local=" + $_.LocalAddress + ":" + $_.LocalPort + " remote=" + $_.RemoteAddress + ":" + $_.RemotePort + " pid=" + $_.OwningProcess + " " + $p.ProcessName) }
Write-Output "=== server log"
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$f = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime | Select-Object -Last 2
foreach($x in $f){
  Write-Output ("--- " + $x.Name + " size=" + $x.Length + " mtime=" + $x.LastWriteTime.ToString('HH:mm:ss'))
  $fs=[IO.File]::Open($x.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
  $ms=New-Object IO.MemoryStream
  $fs.CopyTo($ms); $fs.Close()
  $bytes=$ms.ToArray()
  $gbk=[Text.Encoding]::GetEncoding(936)
  $txt=$gbk.GetString($bytes)
  $lines=$txt -split "`r?`n"
  Write-Output ("lines=" + $lines.Count)
  $lines | Select-Object -Last 40 | ForEach-Object { Write-Output $_ }
}
Write-Output "=== archhook cfg"
Get-Content -LiteralPath 'C:\Windows\Temp\archhook.cfg' -ErrorAction SilentlyContinue
Write-Output "=== archhook log redirect lines (last)"
$al='C:\Windows\Temp\archhook.log'
if(Test-Path $al){
  $fs=[IO.File]::Open($al,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
  $ms=New-Object IO.MemoryStream
  $fs.CopyTo($ms); $fs.Close()
  $t=[Text.Encoding]::UTF8.GetString($ms.ToArray())
  $ls=$t -split "`r?`n"
  Write-Output ("archhook log lines=" + $ls.Count)
  $ls | Select-String -Pattern 'REDIRECT' | Select-Object -Last 30 | ForEach-Object { Write-Output $_.Line }
}
