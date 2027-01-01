$ErrorActionPreference='SilentlyContinue'
"time " + (Get-Date -Format 'HH:mm:ss')
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $b=New-Object byte[] ([int]$fs.Length); [void]$fs.Read($b,0,$b.Length); $fs.Close(); $s=[Text.Encoding]::GetEncoding(936).GetString($b)
$lines=$s -split "`r?`n"
"plain lines=$($lines.Count) bytes=$($b.Length)"
'--- tail 14 ---'
$lines | Select-Object -Last 14 | ForEach-Object { if($_.Length -gt 150){$_.Substring(0,150)}else{$_} }
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB threads=$($_.Threads.Count) hwnd=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
