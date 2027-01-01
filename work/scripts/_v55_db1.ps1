$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($sql){ & $exe @common -e $sql 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ } }
'=== tables ==='
Q "SELECT table_name FROM information_schema.tables WHERE table_schema='player' ORDER BY table_name;" | Out-String -Width 200
'=== baseinfo columns ==='
Q "SHOW COLUMNS FROM player.baseinfo;" | Out-String -Width 200
'=== baseinfo row ==='
Q "SELECT * FROM player.baseinfo LIMIT 2;" | Out-String -Width 300
