$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
$q = @"
SELECT 'user.user' AS t, COUNT(*) c FROM user.user;
SELECT Uin,Name,Password,IP,IsBan,MyInviteCode FROM user.user;
SELECT 'player.player' AS t, COUNT(*) c FROM player.player;
SELECT Uin,IsInTopList,VipFlag,LastLoginTime,NobleID,NobleLevel FROM player.player;
SELECT Uin,Name,License,PlayerID,Money,Point FROM player.baseinfo;
SELECT 'item' AS t, Uin, COUNT(*) c FROM player.item GROUP BY Uin;
SELECT 'itemallnew' AS t, Uin, COUNT(*) c FROM player.itemallnew GROUP BY Uin;
SELECT 'account rows' AS t;
SELECT * FROM user.user LIMIT 5;
"@
$out = & $exe @common -e $q 2>&1 | Where-Object { $_ -notmatch 'Using a password' }
$out | ForEach-Object { Write-Output $_ }
Write-Output "=== columns of user.user"
& $exe @common -N -B -e "SHOW COLUMNS FROM user.user" 2>&1 | Where-Object { $_ -notmatch 'Using a password' } | ForEach-Object { Write-Output $_ }
Write-Output "=== search 1223566602 in all tables user+player (int/char columns)"
foreach($db in @('user','player')){
  $tables = & $exe @common -N -B -e "SELECT table_name FROM information_schema.tables WHERE table_schema='$db'" 2>$null
  foreach($t in $tables){
    $cols = & $exe @common -N -B -e "SELECT column_name,data_type FROM information_schema.columns WHERE table_schema='$db' AND table_name='$t'" 2>$null
    $where = @()
    foreach($line in $cols){ $p=$line -split "`t"; if($p[1] -match 'int|char|text|decimal|varchar'){ $where += ("``" + $p[0] + "`` = '1223566602'") } }
    if($where.Count -gt 0){
      $cnt = & $exe @common -N -B -e ("SELECT COUNT(*) FROM ``$db``.``$t`` WHERE " + ($where -join ' OR ')) 2>$null
      if($cnt -and $cnt.Trim() -ne '0'){ Write-Output ("HIT $db.$t : $cnt") }
    }
  }
}
Write-Output "done"
