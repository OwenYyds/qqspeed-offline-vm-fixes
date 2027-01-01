$b=[System.IO.File]::ReadAllBytes('C:\Windows\Temp\game_plain.log'); $s=[System.Text.Encoding]::GetEncoding(936).GetString($b); $l=$s -split "`n"
"lines=$($l.Count)"
$l | Where-Object { $_ -match 'Error|error|Assertion|assert|fail|Fail|nil value|TopList' } | Select-Object -First 25
