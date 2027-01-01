$ErrorActionPreference='Continue'
$d='C:\Users\owen\Desktop\lua_dump'
$f=Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue
"files=$($f.Count) MB=$([math]::Round(($f|Measure-Object Length -Sum).Sum/1MB,1))"
$f | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
$zip='C:\Windows\Temp\lua_dump_v58.zip'
if(Test-Path $zip){ Remove-Item $zip -Force }
Compress-Archive -Path "$d\*" -DestinationPath $zip -CompressionLevel Fastest -Force
"zip=$((Get-Item $zip).Length)"
Copy-Item -LiteralPath $zip -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_v58.zip' -Force
'copied'
