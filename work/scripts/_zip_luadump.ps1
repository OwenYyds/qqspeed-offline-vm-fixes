$src = 'C:\Users\owen\Desktop\lua_dump'
$zip = 'C:\Windows\Temp\lua_dump_live.zip'
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
Compress-Archive -Path "$src\*" -DestinationPath $zip -CompressionLevel Fastest
$f = Get-Item -LiteralPath $zip
Write-Output "zip size=$($f.Length)"
Copy-Item -LiteralPath $zip -Destination 'C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\lua_dump_live.zip' -Force
Write-Output 'copied'
