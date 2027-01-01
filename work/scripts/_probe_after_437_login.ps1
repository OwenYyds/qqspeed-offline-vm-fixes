$ErrorActionPreference='Continue'
Start-Sleep -Seconds 8
Write-Output ("now=" + (Get-Date -Format 'HH:mm:ss'))
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { Write-Output ("GameApp pid=" + $_.Id + " ws=" + [int]($_.WorkingSet64/1MB) + "MB title=[" + $_.MainWindowTitle + "]") }
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,$enc)
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
Write-Output ("plain lines=" + $lines.Count)
$pat='ProcessLogin|Login Start|LoginGame|OnResponseLogin|RequestGameServer|协议ID=437|协议ID=100|协议ID=529|CResponseLoginPara|loginResult|LOGINSUCCESSED|FillChannel|UpdateMoney|更新背包|没有服务器|startMenu Delay|szm |GotoUIScreen|ReadUserInfoFromLoader'
$sel=$lines | Where-Object { $_ -match $pat }
Write-Output ("matched=" + $sel.Count)
$sel | Select-Object -Last 45 | ForEach-Object { Write-Output $_.Substring(0,[Math]::Min(200,$_.Length)) }
Write-Output "=== srv log ==="
$dir='C:\Games\QQSpeed\服务器\bin\Logs'
$log=Get-ChildItem -LiteralPath $dir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Write-Output ($log.Name + " size=" + $log.Length + " mtime=" + $log.LastWriteTime)
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,$enc)
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$sl=$txt -split "`r?`n"
Write-Output ("srv lines=" + $sl.Count)
$sl | Select-Object -Last 30 | ForEach-Object { Write-Output $_.Substring(0,[Math]::Min(220,$_.Length)) }
