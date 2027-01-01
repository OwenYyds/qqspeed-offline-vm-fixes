$d='C:\Games\QQSpeed\服务器\bin\EncryptKart'
Get-ChildItem -LiteralPath $d | ForEach-Object { "$($_.Name) $($_.Length)" }
'--- 0.yml head ---'
$t=[IO.File]::ReadAllText((Join-Path $d '0.yml'),[Text.Encoding]::UTF8)
$t.Substring(0,[Math]::Min(1200,$t.Length))
