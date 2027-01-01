$m = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
"== tables"; & $m -uroot -p123456 -N -e "select table_name from information_schema.tables where table_schema='player';" 2>$null | Out-String
"== columns with kart"; & $m -uroot -p123456 -N -e "select table_name,column_name from information_schema.columns where table_schema='player' and (column_name like '%kart%' or column_name like '%skin%' or column_name like '%dress%' or column_name like '%shape%');" 2>$null | Out-String
