function Show-File($p){ Write-Output ("=== " + $p); if(Test-Path -LiteralPath $p){ try { Get-Content -LiteralPath $p -Raw -Encoding Default } catch { Write-Output ("ERR " + $_.Exception.Message) } } else { Write-Output "MISSING" } }
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\Userdata\addconfig.ini'
Write-Output "=== Userdata listing"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\QQ飞车单机版\Userdata' -Force -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ($_.Length.ToString() + " " + $_.LastWriteTime.ToString('MM-dd HH:mm') + " " + $_.Name) }
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\QQSpeedEntry.ini'
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\DirSvrInfo1.ini'
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\monitor.log'
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\Player.db'
Show-File 'C:\Games\QQSpeed\QQ飞车单机版\User.db'
Write-Output "=== server bin listing"
Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin' -Force | ForEach-Object { Write-Output ($_.Mode + " " + $_.Length + " " + $_.LastWriteTime.ToString('MM-dd HH:mm') + " " + $_.Name) }
