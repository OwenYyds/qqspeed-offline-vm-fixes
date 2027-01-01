$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
show columns from itemallnew;
show columns from item;
select * from itemallnew where type='EAIT_SKIN' limit 6;
select * from itemallnew where ID in (163029,129099);
select ID,type,Name from itemallnew where type like '%Skin%' limit 30;
select Itemid,ItemNum,Status,ItemType from item where Uin=10105 and Itemid in (select ID from itemallnew where type='EAIT_SKIN') limit 12;
'@
$out = & $mysql -uroot -p123456 --force -e "$q" 2>&1 | Out-String
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbq152_out.txt', $out, [Text.Encoding]::UTF8)
'dbq152 done len=' + $out.Length
