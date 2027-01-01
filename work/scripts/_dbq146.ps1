$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
describe item;
select count(*) as n_item_10105 from item where Uin=10105;
select * from item where Uin=10105 limit 40;
show tables;
'@
& $mysql -uroot -p123456 -e $q 2>$null
