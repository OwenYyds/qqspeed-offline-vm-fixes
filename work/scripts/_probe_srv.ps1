$ErrorActionPreference='Continue'
$out='C:\Windows\Temp\probe_srv_out.txt'
$lines=@()
$lines += '== processes =='
try {
  Get-CimInstance Win32_Process | Where-Object { ($_.Name -match 'server|点我|mysql|GameApp|python|点这|QQSpeed') } | ForEach-Object {
    $lines += ("{0} pid={1} ppid={2} start={3} cmd={4}" -f $_.Name,$_.ProcessId,$_.ParentProcessId,$_.CreationDate,$_.CommandLine)
  }
} catch { $lines += ("proc err: " + $_.Exception.Message) }
$lines += '== netstat :27015 =='
try { $lines += (netstat -ano | Select-String ':27015' | ForEach-Object { $_.ToString() }) } catch {}
$lines += '== Logs =='
try {
  Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | ForEach-Object { $lines += ("{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'), $_.Length, $_.Name) }
} catch { $lines += ("logs err: " + $_.Exception.Message) }
$lines += '== bin dir =='
try {
  Get-ChildItem 'C:\Games\QQSpeed\服务器\bin' | Sort-Object LastWriteTime | ForEach-Object { $lines += ("{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'), $_.Length, $_.Name) }
} catch { $lines += ("bin err: " + $_.Exception.Message) }
$lines | Out-File -Encoding UTF8 $out
Copy-Item $out '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\probe_srv_out.txt' -Force
