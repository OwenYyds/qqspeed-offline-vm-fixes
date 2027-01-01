$q = @'
select table_schema, table_name, column_name from information_schema.columns where (column_name like '%kart%' or table_name like '%kart%') and table_schema in ('player','user') order by 1,2,3;
'@
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' -uroot -p123456 -N -e $q 2>$null
