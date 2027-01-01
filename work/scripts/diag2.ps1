$ErrorActionPreference='Continue'
"=== parents ==="
foreach ($pidX in 7368,4452) {
  $p = Get-CimInstance Win32_Process -Filter "ProcessId=$pidX" -ErrorAction SilentlyContinue
  if ($p) { "pid=$($p.ProcessId) name=$($p.Name) start=$($p.CreationDate) cmd=$($p.CommandLine)" } else { "pid=$pidX not found" }
}
"=== mysql processlist ==="
$env:MYSQL_PWD='123456'
& 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe' --protocol=tcp --host=127.0.0.1 --port=3306 --user=root --table --execute="SHOW STATUS LIKE 'Threads_connected'; SHOW VARIABLES LIKE 'max_connections'; SELECT ID,USER,HOST,DB,COMMAND,TIME,STATE FROM information_schema.PROCESSLIST ORDER BY DB,ID;" 2>&1 | Out-String
Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
"=== mysql error log tail ==="
$errlogs = Get-ChildItem 'C:\ProgramData\MySQL\MySQL Server 8.0\Data' -Filter '*.err' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending
if ($errlogs) { $e=$errlogs[0]; "file=$($e.FullName)"; Get-Content -LiteralPath $e.FullName -Tail 25 -ErrorAction SilentlyContinue | Out-String }
"=== raw hex of missing-connection log line ==="
$lf = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -Filter '20261226020258*' | Select-Object -First 1
$bytes = [IO.File]::ReadAllBytes($lf.FullName)
$hex = ($bytes | ForEach-Object { $_.ToString('x2') }) -join ''
"len=$($bytes.Length)"
# print lines 3-5 hex
$enc = [Text.Encoding]::GetEncoding(936)
$txt = $enc.GetString($bytes)
($txt -split "`r?`n" | Select-Object -First 8) | ForEach-Object { $b=[Text.Encoding]::GetEncoding(936).GetBytes($_); "LINE: $_  ||HEXTAIL: " + (($b[($b.Length-14)..($b.Length-1)] | ForEach-Object { $_.ToString('x2') }) -join ' ') }
"=== sample healthy log head/tail ==="
$s = Get-ChildItem -LiteralPath 'C:\Games\QQSpeed\服务器\bin\Logs' -Filter '20260604124757*' | Select-Object -First 1
if ($s) {
  $fs=[IO.File]::Open($s.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
  $lines=$t -split "`r?`n"; "sample lines=$($lines.Count)"
  "--- head 30 ---"; ($lines | Select-Object -First 30) -join "`n"
  "--- tail 15 ---"; ($lines | Select-Object -Last 15) -join "`n"
}
