$ErrorActionPreference = 'Stop'
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
$env:MYSQL_PWD = '123456'
'--- stopping server processes under C:\Games\QQSpeed ---'
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*' } | ForEach-Object {
  "stopping pid=$($_.Id) name=$($_.ProcessName) path=$($_.Path)"
  try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch { "  stop failed: $($_.Exception.Message)" }
}
Start-Sleep -Seconds 2
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like 'C:\Games\QQSpeed\*' } | Select-Object Id,ProcessName | Format-Table -AutoSize | Out-String

function Import-SqlFile([string]$db, [string]$file) {
  if (-not (Test-Path -LiteralPath $file)) { throw "sql file not found: $file" }
  $fi = Get-Item -LiteralPath $file
  "importing $($fi.Length) bytes from $file into database $db ..."
  $psi = New-Object System.Diagnostics.ProcessStartInfo
  $psi.FileName = $mysql
  $psi.Arguments = "--protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --binary-mode=1 $db"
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
  $fs = [IO.File]::OpenRead($file); $fs.CopyTo($p.StandardInput.BaseStream); $fs.Dispose()
  $p.StandardInput.Close(); $p.WaitForExit()
  "  exit=$($p.ExitCode) elapsed=$([math]::Round(((Get-Date)-$t0).TotalSeconds,1))s"
  $so = $outTask.Result; if ($so) { "  stdout: $($so.Trim())" }
  $se = $errTask.Result; if ($se) { "  stderr: $($se.Trim())" }
}

$rep = 'C:\Games\QQSpeed\服务器\所需替换的数据库'
Import-SqlFile 'player' (Join-Path $rep 'player.sql')
Import-SqlFile 'user' (Join-Path $rep 'user.sql')

'--- counts after import ---'
$tables = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT CONCAT(table_schema,'.',table_name) FROM information_schema.tables WHERE table_schema IN ('player','user') ORDER BY table_schema,table_name;" 2>&1
foreach ($t in $tables) {
  $c = & $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --batch --skip-column-names --execute="SELECT COUNT(*) FROM $t;" 2>&1
  "{0}`t{1}" -f $t, ($c -join ' ')
}
'--- key rows ---'
& $mysql --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --default-character-set=utf8mb4 --table --execute="SELECT Uin,NickName,Gender,GM,Money,Coupons,Level FROM player.baseinfo; SELECT Uin,Account,Name,State,IsBan FROM user.user; SELECT Uin,KartID,PetID,Level FROM player.pet LIMIT 3;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
