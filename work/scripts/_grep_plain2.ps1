$ErrorActionPreference='SilentlyContinue'
$fs=[IO.File]::Open('C:\Windows\Temp\game_plain.log','Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$txt=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines=$txt -split "`r?`n"
"lines=" + $lines.Count
"--- FillChannel lines (last 6)"
$lines | Select-String 'FillChannel' | Select-Object -Last 6 | ForEach-Object { $_.Line }
"--- 背包 lines (last 15)"
$lines | Select-String '背包|更新背包|BagMgr|CItemDataMgr|ItemData' | Select-Object -Last 15 | ForEach-Object { $_.Line }
"--- 频道 lines (last 10)"
$lines | Select-String '频道|Channel' | Select-Object -Last 10 | ForEach-Object { $_.Line }
"--- tail 25"
$lines | Select-Object -Last 25
