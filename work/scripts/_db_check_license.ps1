$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($sql){ & $exe @common -e $sql 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ } }
Write-Output "=== user.user ==="
Q "SELECT Uin,Name,Password,IP,IsBan FROM user.user;"
Write-Output "=== player.player ==="
Q "SELECT Uin,IsInTopList,VipFlag,NobleID,NobleLevel,LastLoginTime FROM player.player;"
Write-Output "=== baseinfo columns ==="
Q "SHOW COLUMNS FROM player.baseinfo;" 
Write-Output "=== baseinfo row ==="
Q "SELECT * FROM player.baseinfo LIMIT 3;"
Write-Output "=== tables like channel/svr/license ==="
Q "SELECT table_name FROM information_schema.tables WHERE table_schema='player' AND (table_name LIKE '%channel%' OR table_name LIKE '%license%' OR table_name LIKE '%server%' OR table_name LIKE '%svr%' OR table_name LIKE '%level%');"
