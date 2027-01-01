$g='C:\Games\QQSpeed\QQ飞车单机版'
Get-ChildItem -LiteralPath $g -File -ErrorAction SilentlyContinue | ForEach-Object { $m=Select-String -LiteralPath $_.FullName -Pattern '27025|27015|proxy|127\.0\.0\.1' -ErrorAction SilentlyContinue | Select-Object -First 2; if($m){ Write-Output ("HIT "+$_.Name+": "+$m[0].Line.Substring(0,[Math]::Min(160,$m[0].Line.Length))) } }
Write-Output '--- ini files top'
Get-ChildItem -LiteralPath $g -File -Include *.ini -ErrorAction SilentlyContinue | ForEach-Object { Write-Output $_.Name }
Write-Output "=== done"
