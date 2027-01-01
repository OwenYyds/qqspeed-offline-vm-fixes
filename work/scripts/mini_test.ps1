$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$sql = '\\Mac\TXtrash\work\scripts\mini_baseinfo.sql'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --execute="SET GLOBAL log_output='TABLE'; SET GLOBAL general_log=ON; TRUNCATE TABLE mysql.general_log; DROP DATABASE IF EXISTS player_mini; CREATE DATABASE player_mini CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;" 2>&1 | Out-String
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $mysql
$psi.Arguments = '--protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --binary-mode=1 player_mini'
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.CreateNoWindow = $true
$p = New-Object System.Diagnostics.Process
$p.StartInfo = $psi
$null = $p.Start()
$outTask = $p.StandardOutput.ReadToEndAsync(); $errTask = $p.StandardError.ReadToEndAsync()
$fs = [IO.File]::OpenRead($sql); $fs.CopyTo($p.StandardInput.BaseStream); $fs.Dispose()
$p.StandardInput.Close(); $p.WaitForExit()
"exit=" + $p.ExitCode + " stderr=" + $errTask.Result
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --execute="SELECT COUNT(*) AS baseinfo_rows FROM player_mini.baseinfo; SELECT event_time, command_type, LEFT(argument,160) AS arg FROM mysql.general_log WHERE command_type='Query' ORDER BY event_time DESC LIMIT 25;" 2>&1 | Out-String
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --execute="SET GLOBAL general_log=OFF;" 2>&1 | Out-Null
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
