$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
'--- queries 1..45 ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT event_time, command_type, LEFT(REPLACE(argument, '\n', ' '), 150) AS q FROM mysql.general_log WHERE command_type IN ('Query','Prepare') ORDER BY event_time ASC LIMIT 45;" 2>&1 | Out-String
'--- around first itemallnew insert ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT event_time, command_type, LEFT(REPLACE(argument, '\n', ' '), 150) AS q FROM mysql.general_log WHERE event_time BETWEEN (SELECT MIN(event_time) - INTERVAL 2 SECOND FROM mysql.general_log WHERE argument LIKE 'INSERT INTO %itemallnew%') AND (SELECT MIN(event_time) + INTERVAL 1 SECOND FROM mysql.general_log WHERE argument LIKE 'INSERT INTO %itemallnew%') ORDER BY event_time ASC LIMIT 25;" 2>&1 | Out-String
'--- substring search for skipped inserts ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT COUNT(*) AS contains_item_insert FROM mysql.general_log WHERE argument LIKE '%INSERT INTO ``item``%'; SELECT COUNT(*) AS contains_baseinfo_insert FROM mysql.general_log WHERE argument LIKE '%INSERT INTO ``baseinfo``%'; SELECT MAX(CHAR_LENGTH(argument)) AS max_arg_len FROM mysql.general_log;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
