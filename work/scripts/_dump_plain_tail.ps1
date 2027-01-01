$f='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
$out = New-Object System.Collections.ArrayList
[void]$out.Add("lines=$($lines.Count)")
for($i=5330;$i -lt $lines.Count;$i++){ [void]$out.Add(("{0}: {1}" -f ($i+1), $lines[$i].Substring(0,[Math]::Min(200,$lines[$i].Length)))) }
[IO.File]::WriteAllLines('C:\Windows\Temp\plain_tail_utf8.txt', $out, (New-Object Text.UTF8Encoding($false)))
Copy-Item 'C:\Windows\Temp\plain_tail_utf8.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_tail_utf8.txt' -Force
"saved"
"=== procs ==="
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed_loader|点这个 别乱点|点我启动服务器' } | ForEach-Object { "{0} parent={1} name={2} start={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,$_.CreationDate }
"=== windows ==="
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
