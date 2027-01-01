$p='C:\Windows\Temp\game_plain.log'
$lines=[IO.File]::ReadAllLines($p,[Text.Encoding]::GetEncoding(936))
"total=$($lines.Count)"
$lines | Select-String -Pattern 'CGameMain|Initialize|初始化|Singleton|DeviceSetting|ChangeDevice' | Select-Object -First 80 | ForEach-Object { $_.Line }
