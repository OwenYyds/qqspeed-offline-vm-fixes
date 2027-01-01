Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "kill GameApp pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-Process | Where-Object { $_.ProcessName -like '点这个*' } | ForEach-Object { "kill launcher pid=$($_.Id) name=$($_.ProcessName)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "still alive $($_.Id)" }
'--- server proc ---'
Get-Process | Where-Object { $_.ProcessName -match '启动服务器|offline|mysql|mysqld' } | ForEach-Object { "  $($_.ProcessName) pid=$($_.Id) start=$($_.StartTime.ToString('MM-dd HH:mm'))" }
'clean done'
