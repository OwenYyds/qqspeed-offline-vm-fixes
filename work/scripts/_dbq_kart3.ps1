$m = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
"== basegametypestatus cols"; & $m -uroot -p123456 -N -e "select column_name from information_schema.columns where table_schema='player' and table_name='basegametypestatus';" 2>$null | Out-String
"== basegametypestatus 10105"; & $m -uroot -p123456 -N -e "select * from player.basegametypestatus where Uin=10105;" 2>$null | Out-String
"== playerpanel"; & $m -uroot -p123456 -N -e "select * from player.playerpanel where Uin=10105;" 2>$null | Out-String
"== baseinfo cols"; & $m -uroot -p123456 -N -e "select column_name from information_schema.columns where table_schema='player' and table_name='baseinfo';" 2>$null | Out-String
