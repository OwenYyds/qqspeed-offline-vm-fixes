$ErrorActionPreference='SilentlyContinue'
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
$lines | Where-Object { $_ -match '\[10780\]' -and $_ -match 'RequestGameServer|OnMyReceive|协议ID=' } | ForEach-Object { $_ } | Select-Object -First 120
