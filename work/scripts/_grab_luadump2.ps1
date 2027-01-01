$d='C:\Users\owen\Desktop\lua_dump'
if (Test-Path $d) {
  $fs = Get-ChildItem $d -File
  "files=" + $fs.Count + " bytes=" + ($fs | Measure-Object Length -Sum).Sum
  $new = $fs | Where-Object { $_.LastWriteTime -gt (Get-Date).AddHours(-8) } | Select-Object -First 10 Name, Length, LastWriteTime
  $new | Format-Table | Out-String
  Compress-Archive -Path "$d\*" -DestinationPath 'C:\Windows\Temp\luadump_now.zip' -Force
  Copy-Item 'C:\Windows\Temp\luadump_now.zip' '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\luadump_now.zip' -Force
  'copied ' + (Get-Item '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\luadump_now.zip').Length
} else { 'NO lua_dump' }
