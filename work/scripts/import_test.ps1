param([string]$Mode = 'raw')
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$sql = 'C:\ProgramData\QQSpeedDbInstaller\payload\database\player.sql'
$env:MYSQL_PWD = '123456'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --execute="DROP DATABASE IF EXISTS player_test; CREATE DATABASE player_test CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;" 2>&1 | Out-Null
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
$outTask = $p.StandardOutput.ReadToEndAsync()
$errTask = $p.StandardError.ReadToEndAsync()
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$t0 = Get-Date
if ($Mode -eq 'fast') {
  $prefix = "SET SESSION sql_log_bin=0;`r`nSET autocommit=0;`r`nSET unique_checks=0;`r`nSET foreign_key_checks=0;`r`n"
  $suffix = "`r`nCOMMIT;`r`nSET foreign_key_checks=1;`r`nSET unique_checks=1;`r`nSET autocommit=1;`r`n"
  $pb = $utf8NoBom.GetBytes($prefix); $sb = $utf8NoBom.GetBytes($suffix)
  $p.StandardInput.BaseStream.Write($pb, 0, $pb.Length)
  $fs = [IO.File]::OpenRead($sql); $fs.CopyTo($p.StandardInput.BaseStream); $fs.Dispose()
  $p.StandardInput.BaseStream.Write($sb, 0, $sb.Length)
} else {
  $fs = [IO.File]::OpenRead($sql); $fs.CopyTo($p.StandardInput.BaseStream); $fs.Dispose()
}
$p.StandardInput.Close()
$p.WaitForExit()
$out = $outTask.Result; $err = $errTask.Result
"mode=$Mode exit=" + $p.ExitCode + " elapsed=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1) + "s"
'--- stdout ---'; $out
'--- stderr ---'; $err
'--- counts ---'
$tables = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT table_name FROM information_schema.tables WHERE table_schema='player_test' ORDER BY table_name;" 2>$null
foreach ($t in $tables) {
  $c = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT COUNT(*) FROM player_test.``$t``;" 2>&1
  "{0}`t{1}" -f $t, ($c -join ' ')
}
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
