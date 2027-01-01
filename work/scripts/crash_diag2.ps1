"--- app events ---"
$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-10)} -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 1000,1001,1002,1026 } | Select-Object -First 8
foreach($e in $ev){ $m = ($e.Message -replace "`r?`n"," "); "EVENT $($e.TimeCreated.ToString('HH:mm:ss')) id=$($e.Id) " + $m.Substring(0,[Math]::Min(300,$m.Length)) }
"--- WER dirs ---"
foreach($d in @('C:\ProgramData\Microsoft\Windows\WER\ReportQueue','C:\ProgramData\Microsoft\Windows\WER\ReportArchive','C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\CrashSightLog','C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64\wesight')){
  if(Test-Path $d){ "== $d"; Get-ChildItem $d -Recurse -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" } }
}
"--- dump files in game ---"
Get-ChildItem 'C:\Games\QQSpeed\QQ飞车单机版' -Recurse -Include *.dmp,*.mdmp -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5 | ForEach-Object { "$($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.FullName)" }
