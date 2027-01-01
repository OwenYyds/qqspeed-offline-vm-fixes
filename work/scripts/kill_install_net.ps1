Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process | Where-Object { $_.ProcessName -like '点这个*' } | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force }
Start-Sleep -Milliseconds 800
$dst='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\libtcmalloc_minimal.dll'
Copy-Item '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_full.dll' $dst -Force
"installed len=$((Get-Item $dst).Length) sha=$((Get-FileHash $dst -Algorithm SHA256).Hash)"
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "still: $($_.ProcessName) $($_.Id)" }
