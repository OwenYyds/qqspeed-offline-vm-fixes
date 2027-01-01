'now=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')
Get-Process -Name GameApp,点这个* -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.Name) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB pm=$([int]($_.PrivateMemorySize64/1MB))MB cpu=$([math]::Round($_.CPU,2))s threads=$($_.Threads.Count) responding=$($_.Responding) mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)] start=$($_.StartTime.ToString('HH:mm:ss'))" }
'--- threads of GameApp (wait states) ---'
$g = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($g) { $g.Threads | Group-Object ThreadState,WaitReason | Sort-Object Count -Descending | Select-Object -First 8 | ForEach-Object { "  $($_.Count) x $($_.Name)" } }
'--- files in temp updated in last 3 min ---'
Get-ChildItem C:\Windows\Temp -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-3) } | Sort-Object LastWriteTime | ForEach-Object { "  $($_.LastWriteTime.ToString('HH:mm:ss')) $($_.Length) $($_.Name)" }
'--- app events last 15 min (1000/1001/1002/1006) ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-15)} -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 1000,1001,1002,1006 } | Select-Object -First 6 | ForEach-Object { "  $($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) " + (($_.Message -replace "`r?`n",' ').Substring(0,[Math]::Min(160,($_.Message -replace "`r?`n",' ').Length))) }
