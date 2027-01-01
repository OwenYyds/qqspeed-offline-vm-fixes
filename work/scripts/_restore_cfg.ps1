$ac='C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml'
$bak=$ac+'.bak-mode28346'
if(Test-Path -LiteralPath $bak){
  Copy-Item -LiteralPath $bak -Destination $ac -Force
  'restored ASpeedConfig.yml from bak-mode28346'
} else { 'NO BACKUP FOUND' }
$enc=[Text.Encoding]::GetEncoding(936)
$lines=$enc.GetString([IO.File]::ReadAllBytes($ac)) -split "`r?`n"
$lines | Where-Object { $_ -match 'mode28346' } | ForEach-Object { 'now: ' + $_ }
(Get-FileHash $ac -Algorithm SHA256).Hash
