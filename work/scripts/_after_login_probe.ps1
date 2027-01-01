Start-Sleep -Seconds 2
"=== procs ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed_loader|点这个 别乱点' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3} start={4}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSet64/1MB),$_.CreationDate }
"=== game_plain.log info ==="
$f='C:\Windows\Temp\game_plain.log'
if(Test-Path $f){ $fi=Get-Item $f; "size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss'))"
  $fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::UTF8); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
  "lines=$($lines.Count)"
  $lines | Select-Object -Last 25 | ForEach-Object { Write-Output $_.Substring(0,[Math]::Min(200,$_.Length)) }
}
"=== srvlog tail 12 ==="
$sf = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs' | Sort-Object LastWriteTime | Select-Object -Last 1
$fs=[IO.File]::Open($sf.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $sl=($sr.ReadToEnd() -split "`r?`n"); $sr.Close(); $fs.Close()
$sl | Select-Object -Last 12 | ForEach-Object { Write-Output $_ }
"=== windows ==="
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
