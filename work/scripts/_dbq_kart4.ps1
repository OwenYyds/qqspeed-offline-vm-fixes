$m = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
"== itemallnew cols"; & $m -uroot -p123456 -N -e "select column_name from information_schema.columns where table_schema='player' and table_name='itemallnew';" 2>$null | Out-String
"== rows"; & $m -uroot -p123456 -e "select * from player.itemallnew where ID in (10020,129099,129287,74362,117936,109569)\G" 2>$null | Out-String
