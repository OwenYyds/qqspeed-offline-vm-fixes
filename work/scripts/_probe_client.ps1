$g='C:\Games\QQSpeed\QQ飞车单机版'
Get-ChildItem -LiteralPath $g -Recurse -Force -Include *.ini,*.cfg,*.txt,*.xml,*.json,*.yml -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\program files|\\\(x86\)|node_modules|WebView2' } | ForEach-Object { $m=Select-String -LiteralPath $_.FullName -Pattern '27025|27015|proxy|127\.0\.0\.1' -ErrorAction SilentlyContinue | Select-Object -First 3; if($m){ Write-Output ("HIT "+$_.FullName); $m | ForEach-Object { Write-Output ("   "+$_.Line.Substring(0,[Math]::Min(200,$_.Line.Length))) } } }
Write-Output "=== done"
