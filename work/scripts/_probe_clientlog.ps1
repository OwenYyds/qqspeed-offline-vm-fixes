$g = 'C:\Games\QQSpeed\QQ飞车单机版'
$logs = Get-ChildItem -LiteralPath "$g\Logs" -File -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8
$logs | Select-Object FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 300
$log = $logs | Where-Object { $_.Name -match '\.log$|\.txt$' } | Select-Object -First 1
if ($log) {
  Write-Output "=== tail $($log.FullName)"
  $t = Get-Content -LiteralPath $log.FullName -Encoding Default -ErrorAction SilentlyContinue
  $t | Select-Object -Last 40
}
Write-Output '=== key hits in newest client log'
if ($log) {
  Select-String -LiteralPath $log.FullName -Pattern 'FillChannel|LoadRoomData|正在为您更新|没有服务器|Assertion failed|登陆校验|UpdateMoney|LoadRoomData|GotoUIScreen\(roomsel' -Encoding Default | Select-Object -Last 20 | ForEach-Object { "$($_.LineNumber): $($_.Line)" }
}
Write-Output '=== game procs'
Get-Process | Where-Object { $_.ProcessName -match 'QQSpeed|GameApp|TQClient' } | Select-Object Id,ProcessName,MainWindowTitle | Format-Table -AutoSize | Out-String
