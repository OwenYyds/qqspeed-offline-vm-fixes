$d='C:\Users\owen\Desktop\lua_dump'
$fs=Get-ChildItem $d -File
"files=" + $fs.Count + " bytes=" + ($fs | Measure-Object Length -Sum).Sum
if (Test-Path 'C:\Windows\Temp\luadump_now.zip') { Remove-Item 'C:\Windows\Temp\luadump_now.zip' -Force }
Compress-Archive -Path "$d\*" -DestinationPath 'C:\Windows\Temp\luadump_now.zip' -CompressionLevel Fastest -Force
Copy-Item 'C:\Windows\Temp\luadump_now.zip' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\luadump_now.zip' -Force
'copied ' + (Get-Item '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\luadump_now.zip').Length
