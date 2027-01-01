$env:MYSQL_PWD='123456'
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SELECT DB, COUNT(*) AS conns FROM information_schema.PROCESSLIST GROUP BY DB;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
