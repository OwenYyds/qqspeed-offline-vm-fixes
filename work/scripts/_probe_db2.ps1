$OutputEncoding=[Console]::OutputEncoding=[Text.Encoding]::UTF8
$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($q){ Write-Output "=== $q"; & $exe @common -e $q 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ } }
Q "SELECT * FROM user.user"
Q "SHOW COLUMNS FROM player.baseinfo"
Q "SELECT * FROM player.baseinfo WHERE Uin=10105"
Q "SELECT Uin,Name,License,PlayerID FROM player.baseinfo"
Q "SELECT COUNT(*) c, MIN(Uin), MAX(Uin) FROM player.player"
Q "SELECT Uin FROM player.player"
Q "SELECT Uin FROM user.user"
Q "SELECT Uin FROM player.baseinfo"
