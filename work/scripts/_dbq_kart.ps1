$m = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$q1 = "select KartID,ShapeSuitID,SkinSuitID,LegendSuitLevel,LegendSuitLevelChoice,ShapeLegendSuitID from player.kartrefit where Uin=10105 and KartID in (10020,129099,129287,74362,117936,109569);"
$q2 = "select ID,Type,Name,Mess from player.itemallnew where ID in (10020,129099,129287,74362,117936,109569);"
$q3 = "select ItemID,Num,Status from player.item where Uin=10105 and ItemID in (10020,129099,129287,74362,117936,109569);"
"== kartrefit"; & $m -uroot -p123456 -N -e $q1 2>$null
"== itemallnew"; & $m -uroot -p123456 -N -e $q2 2>$null
"== item"; & $m -uroot -p123456 -N -e $q3 2>$null
