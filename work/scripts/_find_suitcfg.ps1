$ErrorActionPreference='SilentlyContinue'
$root='C:\Games\QQSpeed\服务器\bin'
$r = Get-ChildItem -Path $root -Recurse -Include *.yml,*.yaml -File | Select-String -Pattern 'ShapeSuitLevel|ShapeSuitID|SuitID' -List | Select-Object -First 20 Path,LineNumber,Line
$r | ForEach-Object { $_.Path + ' : ' + $_.LineNumber + ' : ' + $_.Line.Substring(0,[Math]::Min(120,$_.Line.Length)) }
'---files in Config---'
(Get-ChildItem -Path (Join-Path $root 'Config') -File | Select-Object -ExpandProperty Name) -join ', '
