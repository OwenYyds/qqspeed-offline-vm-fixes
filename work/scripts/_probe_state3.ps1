$ErrorActionPreference='Continue'
Write-Output ('--- now ' + (Get-Date -Format 'HH:mm:ss'))
Get-Process | Where-Object { $_.ProcessName -match 'GameApp|QQSpeed|ChatBrowser|别乱点|Monitor' } | ForEach-Object { '{0} pid={1} start={2:HH:mm:ss} ws={3:N0}MB' -f $_.ProcessName,$_.Id,$_.StartTime,($_.WorkingSet64/1MB) }
Write-Output '--- listeners'
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016,27025 } | ForEach-Object { '{0}:{1} pid={2}' -f $_.LocalAddress,$_.LocalPort,$_.OwningProcess }
Write-Output '--- estab'
Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue | Where-Object { $_.RemotePort -in 27015,27016,27025 -or $_.LocalPort -in 27015,27016 } | ForEach-Object { '{0}:{1}->{2}:{3} pid={4}' -f $_.LocalAddress,$_.LocalPort,$_.RemoteAddress,$_.RemotePort,$_.OwningProcess }
Write-Output '--- fw'
$fw = Get-NetFirewallRule -DisplayName 'Speed*' -ErrorAction SilentlyContinue
Write-Output ('speed rules=' + @($fw).Count)
Write-Output '--- srvlog newest'
$log = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' -Filter '*_log.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if($log){ $log | ForEach-Object { 'log={0} size={1} mtime={2:HH:mm:ss}' -f $_.Name,$_.Length,$_.LastWriteTime }
  $fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $lines = $txt -split "`r?`n" | Where-Object { $_ }
  Write-Output ('lines=' + $lines.Count)
  $lines | Select-Object -Last 25 | ForEach-Object { $_ }
}
Write-Output '--- archhook cfg'
if(Test-Path 'C:\Windows\Temp\archhook.cfg'){ Get-Content 'C:\Windows\Temp\archhook.cfg' -Raw }
Write-Output '--- archhook log'
$al='C:\Windows\Temp\archhook.log'
if(Test-Path $al){ $fi=Get-Item $al; 'alen={0} mtime={1:HH:mm:ss}' -f $fi.Length,$fi.LastWriteTime
  $fs=[IO.File]::Open($al,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs); $sr.BaseStream.Seek([Math]::Max(0,$fs.Length-400000),[IO.SeekOrigin]::Begin) | Out-Null; $sr.ReadLine() | Out-Null; $tail=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $tl=$tail -split "`r?`n" | Where-Object { $_ }
  'tail lines=' + $tl.Count
  $tl | Select-Object -Last 12 | ForEach-Object { $_.Substring(0,[Math]::Min(160,$_.Length)) }
  'REDIRECT total=' + (($tl | Where-Object { $_ -match 'REDIRECT' }) | Measure-Object).Count
}
Write-Output '--- speedconfig'
$cfg='C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml'
if(Test-Path $cfg){ $b=[IO.File]::ReadAllText($cfg,[Text.Encoding]::GetEncoding(936)); $i=$b.IndexOf('tcpLimit'); if($i -ge 0){ $b.Substring($i,160) } }
Write-Output '--- gamelog newest'
$gl = Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -Include '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3
$gl | ForEach-Object { '{0} {1} {2:HH:mm:ss}' -f $_.Name,$_.Length,$_.LastWriteTime }
