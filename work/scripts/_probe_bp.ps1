$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $sr=New-Object IO.StreamReader($fs,$enc); $txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("lines=" + $lines.Count + " now=" + (Get-Date -Format 'HH:mm:ss'))
Write-Output ("437 count=" + (($lines | Where-Object { $_ -match '437' }).Count))
$lines | Where-Object { $_ -match '437|更新背包|IsWaitForGetPlayerItem|CheckGetPlayerItemAfterLogin|cmd_DoCheckGetSvrMsgAfterLogin|GetPlayerItem|背包|GetSvrMsg' } | Select-Object -Last 15 | ForEach-Object { Write-Output ("M " + $_.Substring(0,[Math]::Min(200,$_.Length))) }
Write-Output "--- last 12 ---"
$lines | Select-Object -Last 12 | ForEach-Object { Write-Output ("T " + $_.Substring(0,[Math]::Min(180,$_.Length))) }
