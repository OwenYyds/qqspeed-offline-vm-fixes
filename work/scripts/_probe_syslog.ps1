$l='C:\Games\QQSpeed\服务器\bin\Logs'
$f=Get-ChildItem -LiteralPath $l -Force | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ("latest log file: "+$f.Name+" "+$f.LastWriteTime)
# search all logs for 限制/frequency/tcpLimit/攻击/封
Get-ChildItem -LiteralPath $l -Force | ForEach-Object {
  $c = Get-Content -LiteralPath $_.FullName -Encoding Default -ErrorAction SilentlyContinue | Select-String -Pattern '限制|frequency|tcpLimit|攻击|封|Firewall|127\.0\.0\.1' -List | Select-Object -First 3
  if($c){ Write-Output ("FILE "+$_.Name+" first: "+$c[0].Line.Substring(0,[Math]::Min(120,$c[0].Line.Length))) }
}
Write-Output "=== done"
