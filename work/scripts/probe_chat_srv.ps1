$ErrorActionPreference='Continue'
Write-Output '=== server bin top ==='
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Force | Select-Object Mode,Length,LastWriteTime,Name | Format-Table -AutoSize | Out-String -Width 200
Write-Output '=== server dirs ==='
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器' -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue | Select-Object -First 60 FullName | Format-Table -HideTableHeaders | Out-String -Width 250
Write-Output '=== fetch chatroom_enhanced.html ==='
try {
  $r=Invoke-WebRequest -Uri 'http://127.0.0.1:27016/chatroom_enhanced.html' -UseBasicParsing -TimeoutSec 5
  Write-Output ("status={0} len={1}" -f $r.StatusCode,$r.RawContentLength)
  Set-Content -LiteralPath 'C:\Windows\Temp\chatpage.html' -Value $r.Content -Encoding UTF8
  $c=$r.Content
  if($c.Length -gt 3000){ $c=$c.Substring(0,3000) }
  Write-Output $c
} catch { Write-Output ("fetch err: "+$_.Exception.Message) }
Write-Output '=== CEF logs ==='
$dirs=@('C:\Users\owen\AppData\Local\CEF','C:\Mac\Home\Documents\QQ飞车')
foreach($d in $dirs){
  if(Test-Path -LiteralPath $d){
    Get-ChildItem -LiteralPath $d -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 -and $_.Length -lt 3000000 } | Sort-Object LastWriteTime -Descending | Select-Object -First 25 Length,LastWriteTime,FullName | Format-Table -AutoSize | Out-String -Width 260
  }
}
