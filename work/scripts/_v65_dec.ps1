$ErrorActionPreference='SilentlyContinue'
$o=@()
$o += Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'DEC437' -Encoding ascii | ForEach-Object { $_.Line } | Select-Object -Last 12
$o += '--- tail ---'
$o += Get-Content 'C:\Windows\Temp\archhook.log' -Tail 6
$o | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v65_dec.txt' -Encoding UTF8
