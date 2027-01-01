Start-Sleep -Seconds 3
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("GameApp pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB title=[" + $_.MainWindowTitle + "] start=" + $_.StartTime.ToString('HH:mm:ss')) }
if (-not (Get-Process -Name GameApp -ErrorAction SilentlyContinue)) { Write-Output "GameApp NOT RUNNING" }
$fi=Get-Item 'C:\Windows\Temp\game_plain.log'; Write-Output ("plain size=" + $fi.Length + " mtime=" + $fi.LastWriteTime.ToString('HH:mm:ss'))
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open($fi.FullName,'Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"; Write-Output ("lines=" + $lines.Count)
$lines | Select-Object -Last 6 | ForEach-Object { Write-Output ("  T " + $_.Substring(0,[Math]::Min(160,$_.Length))) }
$pat='TopListMgr|CreateOtherModule|Login Start Type|ProcessLogin|RequestGameServer|GotoUIScreen|Login Failed|FillChannel|更新背包|没有服务器|协议ID=437|OnResponseLogin2|LoadRoomData'
$lines | Where-Object { $_ -match $pat } | Select-Object -Last 25 | ForEach-Object { Write-Output ("  K " + $_.Substring(0,[Math]::Min(170,$_.Length))) }
