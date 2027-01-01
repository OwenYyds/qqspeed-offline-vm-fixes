$f='C:\Windows\Temp\game_plain.log'
$fs=[IO.File]::Open($f,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936)); $lines=$sr.ReadToEnd() -split "`r?`n"; $sr.Close(); $fs.Close()
"lines=$($lines.Count)"
$out=New-Object System.Collections.ArrayList
for($i=[Math]::Max(0,$lines.Count-30);$i -lt $lines.Count;$i++){ [void]$out.Add(("{0}: {1}" -f ($i+1), $lines[$i].Substring(0,[Math]::Min(200,$lines[$i].Length)))) }
[IO.File]::WriteAllLines('C:\Windows\Temp\plain_now_utf8.txt',$out,(New-Object Text.UTF8Encoding($false)))
Copy-Item 'C:\Windows\Temp\plain_now_utf8.txt' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_now_utf8.txt' -Force
"pids active: " + (($lines | Select-Object -Last 200 | ForEach-Object { if($_ -match '^\[(\d+)\]'){ $Matches[1] } } | Sort-Object -Unique) -join ',')
