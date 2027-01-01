$m='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q=@()
$q+="SHOW DATABASES;"
$q+="SELECT TABLE_SCHEMA,TABLE_NAME FROM information_schema.TABLES WHERE TABLE_NAME LIKE '%login%' OR TABLE_NAME LIKE '%account%' OR TABLE_NAME LIKE '%user%';"
foreach($s in $q){ $o = & $m -uroot -p123456 -N -e $s 2>$null | Out-String; $o }
