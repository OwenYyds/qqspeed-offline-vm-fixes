$base = Split-Path (Get-Process GameApp | Select-Object -First 1).Path -Parent
"base=$base"
Get-ChildItem $base -Directory | Select-Object -First 30 Name | Format-Table | Out-String
Get-ChildItem (Join-Path $base 'res') -ErrorAction SilentlyContinue | Select-Object -First 20 Name,Length | Format-Table | Out-String
Get-ChildItem $base -Filter *.vfs | Select-Object Name,Length | Format-Table | Out-String
Get-ChildItem (Join-Path $base 'res\uires') -ErrorAction SilentlyContinue | Select-Object -First 10 Name | Format-Table | Out-String
