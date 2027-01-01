$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --table --execute="SELECT Uin,NickName,Gender,GM,Money,Coupons FROM player.baseinfo; SELECT Uin,Account,Name,State,IsBan FROM user.user; SELECT * FROM player.player;" 2>&1 | Out-String
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --table --execute="SELECT Uin,KartID,PetID FROM player.pet LIMIT 3; SELECT Uin,ItemID,Quantity FROM player.item LIMIT 3;" 2>&1 | Out-String
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SELECT user,host,plugin FROM mysql.user WHERE user='root'; SHOW VARIABLES LIKE 'event_scheduler';" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
