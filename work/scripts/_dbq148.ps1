$ErrorActionPreference='Continue'
$mysql='C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
& $mysql -uroot -p123456 -e (Get-Content -Raw 'C:\Windows\Temp\dbq148.sql') 2>&1 | ForEach-Object { $_.ToString() }
