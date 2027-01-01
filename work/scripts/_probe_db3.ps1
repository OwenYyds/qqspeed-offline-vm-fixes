$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($q){ Write-Output "=== $q"; & $exe @common -e $q 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ } }
Q "SHOW TABLES FROM player_mini"
Q "SHOW TABLES FROM player_test"
Q "SELECT Uin,NickName,License FROM player_mini.baseinfo LIMIT 5"
Q "SELECT Uin,NickName,License FROM player_test.baseinfo LIMIT 5"
Q "SELECT * FROM player_mini.player LIMIT 5"
Q "SELECT * FROM player_test.player LIMIT 5"
Q "SELECT Uin,NickName FROM player.baseinfo"
Q "SELECT COUNT(*) FROM player.item WHERE Uin=10105"
Q "SELECT COUNT(*) FROM player.itemallnew WHERE Uin=10105"
