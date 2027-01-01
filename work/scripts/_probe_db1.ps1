$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($q){ Write-Output "=== $q"; & $exe @common -e $q 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ } }
Q "SHOW DATABASES"
Q "SELECT Uin,Name,Password,IP,IsBan,MyInviteCode FROM user.user"
Q "SELECT Uin,Name,License,PlayerID,Money,Point FROM player.baseinfo"
Q "SELECT * FROM player.player LIMIT 3"
Q "SHOW TABLES FROM user"
Q "SHOW TABLES FROM player"
