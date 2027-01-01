$exe = 'C:\Games\QQSpeed\服务器\bin\点我启动服务器 别乱点.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "server exe not found: $exe" }
$wd = Split-Path -Parent $exe
$logDir = Join-Path $wd 'Logs'
"before start, logs:"
Get-ChildItem -LiteralPath $logDir -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
$p = Start-Process -FilePath $exe -WorkingDirectory $wd -PassThru
"started server pid=" + $p.Id + " at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 3
Get-Process -Id $p.Id -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,Responding,MainWindowTitle | Format-List | Out-String
