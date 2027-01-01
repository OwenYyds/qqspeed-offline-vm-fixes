[Console]::OutputEncoding=[Text.Encoding]::UTF8
$ErrorActionPreference='SilentlyContinue'
$exe='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$common=@('--user=root','--password=123456','--host=127.0.0.1','--port=3306','--protocol=TCP','--default-character-set=utf8mb4')
function Q($sql){ & $exe @common -N -B -e $sql 2>$null }
Write-Output "=== user.user"
Q "SELECT Uin,Name,Password,IsBan,LastLoginTime,ConnID FROM user.user"
Write-Output "=== player.player"
Q "SELECT * FROM player.player"
Write-Output "=== baseinfo"
Q "SELECT Uin,NickName,PlayerID,License,Experience,Money FROM player.baseinfo LIMIT 5"
Write-Output "=== columns baseinfo"
Q "SHOW COLUMNS FROM player.baseinfo"
Write-Output "=== search values in user/player tables"
$vals = @('1223566602','1087373318','12001')
foreach($db in @('user','player')){
  $tables = Q "SELECT table_name FROM information_schema.tables WHERE table_schema='$db' AND table_type='BASE TABLE'"
  foreach($t in $tables){
    $cols = Q "SELECT column_name,data_type FROM information_schema.columns WHERE table_schema='$db' AND table_name='$t'"
    foreach($line in $cols){
      $p = "$line" -split "`t"; $c=$p[0]; $dt=$p[1]
      if ($dt -match 'int|decimal|char|text|varchar|bigint|smallint|tinyint') {
        foreach($v in $vals){
          $cond = if ($dt -match 'char|text') { "``$c`` LIKE '%$v%'" } else { "``$c`` = $v" }
          $cnt = Q "SELECT COUNT(*) FROM ``$db``.``$t`` WHERE $cond"
          if ($cnt -and [int64]$cnt -gt 0) { Write-Output ("HIT $db.$t.$c ($dt) value=$v count=$cnt") }
        }
      }
    }
  }
}
Write-Output "=== done"
