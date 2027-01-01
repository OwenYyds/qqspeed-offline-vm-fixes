$ErrorActionPreference='SilentlyContinue'
Get-Process powershell | Where-Object {$_.Id -ne $PID} | ForEach-Object { try { $_.CloseMainWindow() | Out-Null } catch {} }
$p=Get-Process GameApp
"game ws=$($p.WorkingSet64) resp=$($p.Responding)"
$enc=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$len=[int][Math]::Min(40000,$fs.Length)
$fs.Seek(-$len,'End')|Out-Null
$b=New-Object byte[] $len
$fs.Read($b,0,$len)|Out-Null
$fs.Close()
$t=$enc.GetString($b)
$lines=$t -split "`r?`n"
"lines=$($lines.Count)"
$lines | Select-Object -Last 60 | ForEach-Object { $_.Substring(0,[Math]::Min(220,$_.Length)) }
