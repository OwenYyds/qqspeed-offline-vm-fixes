$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
select 'item_total', count(*) from item where Uin=10105;
select Status, ItemType, count(*) from item where Uin=10105 group by Status, ItemType;
select 'itemallnew_skin', count(*) from itemallnew where type like '%Skin%';
select 'itemallnew_types', count(distinct type) from itemallnew;
select type, count(*) c from itemallnew group by type order by c desc limit 25;
select 'item_join_types' , a.type, count(*) from item i left join itemallnew a on a.ID=i.Itemid where i.Uin=10105 group by a.type order by 3 desc limit 30;
select 'skin_rows', ID, type, Name, SubType, Param1, Param2 from itemallnew where type like '%Skin%' limit 20;
select 'kart_163029', * from itemallnew where ID=163029;
select 'kart_129099', * from itemallnew where ID=129099;
show columns from itemallnew;
show columns from item;
'@
$out = & $mysql -uroot -p123456 --force -e "$q" 2>$null | Out-String
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbq151_out.txt', $out, [Text.Encoding]::UTF8)
'dbq151 done len=' + $out.Length
