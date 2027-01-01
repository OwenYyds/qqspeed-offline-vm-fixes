# list other interesting logs in game dir: APPLOG.txt, Errors folder, stdout/stderr
$g='C:\Games\QQSpeed\QQ飞车单机版'
foreach ($rel in 'Logs\APPLOG.txt','Errors\脚本错误.txt','stderr.log','stdout.log','monitor.log','Logs\QQDownloadAssistant.log') {
  $p = Join-Path $g $rel
  if (Test-Path -LiteralPath $p) { $it=Get-Item -LiteralPath $p; "=== $rel size=$($it.Length) time=$($it.LastWriteTime.ToString('HH:mm:ss'))"; if ($it.Length -lt 6000) { Get-Content -LiteralPath $p -Tail 30 } }
}
