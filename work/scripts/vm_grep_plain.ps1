$gp='C:\Windows\Temp\game_plain.log'
$lines=Get-Content -LiteralPath $gp -Encoding UTF8
$lines | Where-Object { $_ -match 'UIGlobalAppend|UIGlobal\.lua|LoadLuaFile LuaDoFile file:\[Res/uires/UIGlobal' } | Select-Object -First 12 | ForEach-Object { $_.Substring(0,[Math]::Min(190,$_.Length)) }
