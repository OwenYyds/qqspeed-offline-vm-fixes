'=== QQSpeedDbInstaller dir ==='
Get-ChildItem 'C:\ProgramData\QQSpeedDbInstaller' -Recurse -ErrorAction SilentlyContinue | Select-Object FullName,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 220
'=== log files content (tail) ==='
Get-ChildItem 'C:\ProgramData\QQSpeedDbInstaller' -Recurse -Include *.log,*.txt -ErrorAction SilentlyContinue | ForEach-Object { "----- $($_.FullName) -----"; Get-Content -LiteralPath $_.FullName -Tail 40 -Encoding UTF8 }
'=== port 3306 ==='
Get-NetTCPConnection -State Listen -LocalPort 3306 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String
'=== mysql query ==='
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
if (Test-Path $mysql) {
  & $mysql -uroot -p123456 -N -e "SHOW DATABASES; SELECT COUNT(*) FROM player.baseinfo; SELECT COUNT(*) FROM player.player; SELECT Uin,Name,Password,IP,isban FROM user.user;" 2>&1 | Out-String
}
'=== my.ini ==='
Get-Content 'C:\ProgramData\MySQL\MySQL Server 8.0\my.ini' -Encoding UTF8 | Out-String
