$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$sql = 'C:\ProgramData\QQSpeedDbInstaller\payload\database\player.sql'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --execute="SET GLOBAL log_output='TABLE'; SET GLOBAL general_log=ON; TRUNCATE TABLE mysql.general_log; DROP DATABASE IF EXISTS player_test; CREATE DATABASE player_test CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;" 2>&1 | Out-Null
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $mysql
$psi.Arguments = '--protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --binary-mode=1 player_test'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true
$p = New-Object System.Diagnostics.Process
$p.StartInfo = $psi
$null = $p.Start()
$outTask = $p.StandardOutput.ReadToEndAsync(); $errTask = $p.StandardError.ReadToEndAsync()
$t0 = Get-Date
$fs = [IO.File]::OpenRead($sql); $fs.CopyTo($p.StandardInput.BaseStream); $fs.Dispose()
$p.StandardInput.Close(); $p.WaitForExit()
"raw import exit=" + $p.ExitCode + " elapsed=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1) + "s stderr=" + $errTask.Result
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --execute="SET GLOBAL general_log=OFF;" 2>&1 | Out-Null
'--- general_log summary by command ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT command_type, COUNT(*) FROM mysql.general_log GROUP BY command_type;" 2>&1 | Out-String
'--- INSERT counts seen by server ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT SUBSTRING_INDEX(SUBSTRING_INDEX(argument, '``', 2), '``', -1) AS tbl, COUNT(*) AS n FROM mysql.general_log WHERE command_type='Query' AND argument LIKE 'INSERT INTO %' GROUP BY tbl ORDER BY tbl;" 2>&1 | Out-String
'--- last 12 queries ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT event_time, LEFT(REPLACE(argument, '\n', ' '), 140) FROM mysql.general_log WHERE command_type='Query' ORDER BY event_time DESC LIMIT 12;" 2>&1 | Out-String
'--- actual counts ---'
$tables = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT table_name FROM information_schema.tables WHERE table_schema='player_test' ORDER BY table_name;" 2>$null
foreach ($t in $tables) {
  $c = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT COUNT(*) FROM player_test.``$t``;" 2>&1
  if (($c -join '') -ne '0') { "{0}`t{1}" -f $t, ($c -join ' ') }
}
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
