$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
select ID,Type,Mess,Name from itemallnew where ID in (153755,144528,168544,157740,157739,158401,158400,168547,132203,168663,138418,132204,132205,132206,132207,132208);
select 'SkinIDs_sample', group_concat(ID order by ID separator ',') from (select ID from itemallnew where type='EAIT_SKIN' order by ID limit 40) t;
select 'skins_in_item', count(*) from item i join itemallnew a on a.ID=i.Itemid where i.Uin=10105 and a.type='EAIT_SKIN';
'@
$out = & $mysql -uroot -p123456 --force -e "$q" 2>$null | Out-String
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbq153_out.txt', $out, [Text.Encoding]::UTF8)
'dbq153 done len=' + $out.Length
