Get-Process -Name GameApp -ErrorAction SilentlyContinue | Stop-Process -Force
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$p = Start-Process -FilePath (Join-Path $rd 'GameApp.exe') -WorkingDirectory $rd -PassThru
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss)"
for($i=0;$i -lt 24;$i++){
  Start-Sleep -Milliseconds 1000
  $q=Get-Process -Id $p.Id -ErrorAction SilentlyContinue
  if(-not $q){ "DEAD at $(Get-Date -Format HH:mm:ss) after $i s exit=$($p.ExitCode)"; break }
  $t = $q.TotalProcessorTime.TotalMilliseconds
  "t=$i cpu=$([int]$t) wsh=$([int]($q.WorkingSet64/1MB)) threads=$($q.Threads.Count) hwnd=$($q.MainWindowHandle) title=[$($q.MainWindowTitle)]"
}
# copy crash info & logs
$ci=Get-ChildItem -LiteralPath (Join-Path $rd 'wesight\crashsight_data') -Filter 'crash_data.info_*' | Sort LastWriteTime -Desc | Select -First 1
if($ci){ "crashinfo: $($ci.Name) $($ci.Length) $($ci.LastWriteTime.ToString('HH:mm:ss'))" }
