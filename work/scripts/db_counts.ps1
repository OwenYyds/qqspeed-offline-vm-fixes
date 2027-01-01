$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
$sql = "SELECT 'baseinfo', COUNT(*) FROM player.baseinfo UNION ALL SELECT 'player', COUNT(*) FROM player.player UNION ALL SELECT 'itemallnew', COUNT(*) FROM player.itemallnew UNION ALL SELECT 'item', COUNT(*) FROM player.item UNION ALL SELECT 'kartrefit', COUNT(*) FROM player.kartrefit UNION ALL SELECT 'pet', COUNT(*) FROM player.pet UNION ALL SELECT 'user', COUNT(*) FROM user.user;"
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute=$sql 2>&1 | Out-String
'--- user table ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT * FROM user.user;" 2>&1 | Out-String
'--- player row ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT * FROM player.player; SELECT Uin,Name FROM player.baseinfo;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
'--- mysql err log tail ---'
Get-ChildItem 'C:\ProgramData\MySQL\MySQL Server 8.0\Data' -Filter '*.err' | ForEach-Object { Get-Content -LiteralPath $_.FullName -Tail 15 | Out-String }
