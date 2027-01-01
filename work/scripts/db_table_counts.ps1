$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
$tables = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT table_name FROM information_schema.tables WHERE table_schema='player' ORDER BY table_name;" 2>$null
foreach ($t in $tables) {
  $c = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT COUNT(*) FROM player.``$t``;" 2>&1
  "{0}`t{1}" -f $t, ($c -join ' ')
}
'--- baseinfo row ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT * FROM player.baseinfo;" 2>&1 | Out-String
'--- player row ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT * FROM player.player;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
