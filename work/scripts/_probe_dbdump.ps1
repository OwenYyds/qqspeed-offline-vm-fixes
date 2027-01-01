$ErrorActionPreference='Continue'
$dump='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe'
$out='C:\Windows\Temp\dbdump_now.sql'
& $dump --user=root --password=123456 --host=127.0.0.1 --port=3306 --protocol=TCP --default-character-set=utf8mb4 --databases player user player_mini player_test --skip-extended-insert --skip-comments --single-transaction 2>$null | Out-File -FilePath $out -Encoding utf8
$dst='\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\dbdump_now.sql'
Copy-Item -LiteralPath $out -Destination $dst -Force
"dump size: " + (Get-Item $out).Length
