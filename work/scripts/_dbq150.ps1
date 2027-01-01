$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q = @'
use player;
select 'skinitem_n' k, count(*) v from skinitem union all select 'kartrefit_n', count(*) from kartrefit union all select 'pet_n', count(*) from pet union all select 'petitem_n', count(*) from petitem union all select 'kartskill_n', count(*) from kartskill union all select 'mechskinaward_n', count(*) from mechskinaward;
select * from skinitem limit 20;
select * from pet;
select * from petitem limit 6;
select 'refit_skin_nonnull', count(*) from kartrefit where SkinSuitID is not null and SkinSuitID<>0;
select 'refit_shape_nonnull', count(*) from kartrefit where ShapeSuitID is not null and ShapeSuitID<>0;
select 'refit_leg_nonnull', count(*) from kartrefit where ShapeLegendSuitID is not null and ShapeLegendSuitID<>0;
select KartID,SkinSuitID,ShapeSuitID,ShapeLegendSuitID,LegendSuitLevel,LegendSuitLevelChoice from kartrefit where (SkinSuitID is not null and SkinSuitID<>0) or (ShapeSuitID is not null and ShapeSuitID<>0) or (ShapeLegendSuitID is not null and ShapeLegendSuitID<>0) limit 30;
select * from kartrefit where KartID in (129099,163029) limit 10;
select 'item_status1', count(*) from item where Uin=10105 and Status=1;
select Itemid,ItemNum,Status,ItemType,WareHouse,CurrentEquipColorationPlanId,AvailPeriod from item where Uin=10105 and Status=1 limit 60;
'@
$out = & $mysql -uroot -p123456 --force -e "$q" 2>$null | Out-String
[IO.File]::WriteAllText('\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\dbq150_out.txt', $out, [Text.Encoding]::UTF8)
'dbq150 done len=' + $out.Length
