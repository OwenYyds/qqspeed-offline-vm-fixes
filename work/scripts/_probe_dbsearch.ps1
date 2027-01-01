$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
$q = @"
SELECT Uin,NickName,Signature,License,Level FROM player.baseinfo;
SELECT Uin,NickName,Signature,License,Level FROM player_mini.baseinfo;
SELECT COUNT(*) FROM player_mini.baseinfo;
SELECT COUNT(*) FROM player_test.baseinfo;
SELECT * FROM user.server LIMIT 5;
SELECT * FROM user.configs LIMIT 10;
SELECT * FROM user.ipconfig LIMIT 5;
SELECT * FROM player.sequence;
SELECT * FROM user.sequence;
SELECT * FROM player.player;
"@
& $exe @common -e $q 2>&1 | Where-Object { $_ -notmatch 'Using a password' }
Write-Output "=== text-column search for old identity"
$needles = @('嗨丶你的老狗','醉舞经阁半卷书','1223566602','1087373318','12001')
foreach($db in @('user','player','player_mini','player_test')){
  $tables = & $exe @common -N -B -e "SELECT table_name FROM information_schema.tables WHERE table_schema='$db'" 2>$null
  foreach($t in $tables){
    $cols = & $exe @common -N -B -e "SELECT column_name,data_type FROM information_schema.columns WHERE table_schema='$db' AND table_name='$t' AND data_type IN ('char','varchar','text','mediumtext','longtext','tinytext')" 2>$null
    if(-not $cols){ continue }
    $conds = @()
    foreach($c in $cols){ $p=$c -split "`t"; $conds += "``$($p[0])`` LIKE '%$($needles[0])%' OR ``$($p[0])`` LIKE '%$($needles[1])%'" }
    $sql = "SELECT '$db.$t' src FROM ``$db``.``$t`` WHERE ($($conds -join ') OR (')) LIMIT 1"
    $r = & $exe @common -N -B -e $sql 2>$null
    if($r){ Write-Output "TEXT HIT: $r" }
    $numcols = & $exe @common -N -B -e "SELECT column_name FROM information_schema.columns WHERE table_schema='$db' AND table_name='$t' AND data_type IN ('int','bigint','smallint','mediumint','tinyint','decimal')" 2>$null
    $nconds=@()
    foreach($c in $numcols){ $nconds += "``$c`` IN (1223566602,1087373318,12001)" }
    if($nconds){
      $sql2 = "SELECT '$db.$t' src FROM ``$db``.``$t`` WHERE $($nconds -join ' OR ') LIMIT 1"
      $r2 = & $exe @common -N -B -e $sql2 2>$null
      if($r2){ Write-Output "NUM HIT: $r2" }
    }
  }
}
Write-Output "=== done"
