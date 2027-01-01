Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameApp|点这个|QQSpeed|ACE|登录器' } | ForEach-Object {
  "stop pid=$($_.Id) name=$($_.ProcessName) ws=$([int]($_.WorkingSet64/1MB))MB title=[$($_.MainWindowTitle)]"
  Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue
}
Start-Sleep -Seconds 2
"remaining:"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameApp|点这个|QQSpeed|ACE|登录器' } | ForEach-Object { "  still pid=$($_.Id) $($_.ProcessName)" }
"=== cleanup done ==="
