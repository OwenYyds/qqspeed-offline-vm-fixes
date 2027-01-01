$ErrorActionPreference='SilentlyContinue'
$o=@()
$p='C:\Windows\Temp\archhook.log'
$m=Select-String -Path $p -Pattern 'FORCE flag4cf20|CLEAR bit3|SKIP msgid|NET EXPAND #|INJECT msgid|DEC437|WRAPCHK|ENC437|WRAP437|TK437' -Encoding ascii
$o += ("matched lines: " + $m.Count)
$o += $m | ForEach-Object { $_.Line } | Select-Object -Last 60
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v66_arch_stats.txt' -Encoding UTF8
