$f='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
$out = New-Object System.Collections.ArrayList
[void]$out.Add("lines=$($lines.Count)")
for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match '^\[5204\]'){ [void]$out.Add(("{0}: {1}" -f ($i+1), $lines[$i].Substring(0,[Math]::Min(220,$lines[$i].Length)))) } }
[void]$out.Add("=== last 25 raw lines")
for($i=[Math]::Max(0,$lines.Count-25);$i -lt $lines.Count;$i++){ [void]$out.Add(("{0}: {1}" -f ($i+1), $lines[$i].Substring(0,[Math]::Min(220,$lines[$i].Length)))) }
[IO.File]::WriteAllLines('C:\Windows\Temp\p5204_utf8.txt', $out, (New-Object Text.UTF8Encoding($false)))
Copy-Item 'C:\Windows\Temp\p5204_utf8.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\p5204_utf8.txt' -Force
"saved; total=" + $lines.Count
"=== GameApp procs ==="
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe'" | ForEach-Object { "pid=$($_.ProcessId) ppid=$($_.ParentProcessId) start=$($_.CreationDate) wsMB=$([int]($_.WorkingSet64/1MB))" }
"=== crash dumps / eventlog ==="
Get-ChildItem 'C:\Users\owen\AppData\Local\CrashDumps','C:\ProgramData\Microsoft\Windows\WER' -Recurse -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 5 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" }
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-15)} -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 1000,1001,1002 } | Select-Object -First 5 | ForEach-Object { "EVENT $($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id): " + ($_.Message -replace "`r?`n",' ').Substring(0,[Math]::Min(300,$_.Message.Length)) }
