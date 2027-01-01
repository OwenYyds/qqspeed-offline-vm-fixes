$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
describe pet;
describe petitem;
describe skinitem;
describe kartrefit;
describe kartskill;
describe kartstonenew;
describe mechskinaward;
describe itemallnew;
select 'pet' t, count(*) n from pet union all
select 'petitem', count(*) from petitem union all
select 'skinitem', count(*) from skinitem union all
select 'kartrefit', count(*) from kartrefit union all
select 'kartskill', count(*) from kartskill union all
select 'kartstonenew', count(*) from kartstonenew union all
select 'mechskinaward', count(*) from mechskinaward union all
select 'itemallnew', count(*) from itemallnew;
select * from pet limit 5;
select * from petitem limit 5;
select * from skinitem limit 5;
select * from kartrefit limit 5;
select * from kartskill limit 5;
select * from kartstonenew limit 5;
select * from mechskinaward limit 5;
'@
& $mysql -uroot -p123456 -e $q 2>&1 | ForEach-Object { $_.ToString() }
