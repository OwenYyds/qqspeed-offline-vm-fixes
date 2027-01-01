$ErrorActionPreference='SilentlyContinue'
$out=@()
Copy-Item 'C:\Windows\Temp\game_plain.log' '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\plain_v63b.log' -Force
$out += '--- archhook 437/RGS lines ---'
$out += (Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern 'ENC437|WRAP437|msgid=437|RGS #|RGS-OUT #' | Select-Object -Last 16 | ForEach-Object { $_.Line })
$out += '--- procs ---'
$out += Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding)" }
$out | Set-Content '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vm_tail63d.txt' -Encoding UTF8
