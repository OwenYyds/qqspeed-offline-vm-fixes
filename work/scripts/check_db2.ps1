'=== service & port ==='
Get-Service MySQL80 | Select-Object Name,Status,StartType | Format-Table -AutoSize | Out-String
Get-NetTCPConnection -State Listen -LocalPort 3306 -ErrorAction SilentlyContinue | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize | Out-String
'=== mysql query ==='
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp -h127.0.0.1 -P3306 -uroot -N -e "SHOW DATABASES; SELECT 'baseinfo', COUNT(*) FROM player.baseinfo; SELECT 'player', COUNT(*) FROM player.player; SELECT Uin,Name,Password,IP,isban FROM user.user;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
'=== my.ini tail ==='
Get-Content 'C:\ProgramData\MySQL\MySQL Server 8.0\my.ini' -Tail 8 | Out-String
'=== ProgramData MySQL dir ==='
Get-ChildItem 'C:\ProgramData\MySQL\MySQL Server 8.0' -Force | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
