$ErrorActionPreference='SilentlyContinue'
"time " + (Get-Date -Format 'HH:mm:ss')
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite'); $b=New-Object byte[] $fs.Length; [void]$fs.Read($b,0,$b.Length); $fs.Close(); $s=[Text.Encoding]::GetEncoding(936).GetString($b)
$lines=$s -split "`r?`n"
"plain lines=$($lines.Count) bytes=$($b.Length)"
'--- last 24 ---'
$lines | Select-Object -Last 24 | ForEach-Object { if($_.Length -gt 160){$_.Substring(0,160)}else{$_} }
'--- events ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-8)} -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'Application Error|Windows Error Reporting|Application Hang' } | Select-Object -First 6 | ForEach-Object { $m=($_.Message -replace '\s+',' '); $_.TimeCreated.ToString('HH:mm:ss') + ' [' + $_.ProviderName + '] ' + $m.Substring(0,[Math]::Min(300,$m.Length)) }
'--- archhook lines ---'
$ah=Get-Content 'C:\Windows\Temp\archhook.log' -Encoding UTF8
"archhook lines=$($ah.Count)"
$ah | Select-Object -Last 12 | ForEach-Object { if($_.Length -gt 200){$_.Substring(0,200)}else{$_} }
