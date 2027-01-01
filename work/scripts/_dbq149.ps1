$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
show tables;
describe kartrefit;
describe skinitem;
describe pet;
describe petitem;
describe kartstonenew;
describe kartskill;
select Uin,count(*) from kartrefit group by Uin;
select Uin,count(*) from skinitem group by Uin;
select Uin,count(*) from petitem group by Uin;
select * from pet;
select * from kartrefit where Uin=10105 limit 12;
select * from item where Uin=10105 and status=1 limit 40;
'@
Set-Content -LiteralPath 'C:\Windows\Temp\dbq149.sql' -Value $q -Encoding UTF8
$out = & $mysql -uroot -p123456 -e "$q" 2>&1 | Out-String
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbq149_out.txt', $out, [Text.Encoding]::UTF8)
'dbq149 done len=' + $out.Length
