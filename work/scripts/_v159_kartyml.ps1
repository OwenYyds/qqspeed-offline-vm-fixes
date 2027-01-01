$d='C:\Games\QQSpeed\服务器\bin\Kart'
Get-ChildItem -LiteralPath $d | Select-Object -First 12 | ForEach-Object { "$($_.Name) $($_.Length)" }
$t=[IO.File]::ReadAllText((Join-Path $d '129099.yml'),[Text.Encoding]::UTF8)
"--- 129099.yml len=$($t.Length) ---"
$t.Substring(0,[Math]::Min(1500,$t.Length))
