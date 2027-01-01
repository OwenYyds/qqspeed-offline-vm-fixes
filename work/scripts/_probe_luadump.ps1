$d = 'C:\Users\owen\Desktop\lua_dump'
if (Test-Path -LiteralPath $d) {
  $f = Get-ChildItem -LiteralPath $d -File
  Write-Output "count=$($f.Count)"
  $f | Sort-Object LastWriteTime -Descending | Select-Object -First 15 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
} else { Write-Output 'NO lua_dump dir' }
Write-Output '=== desktop dirs'
Get-ChildItem -LiteralPath 'C:\Users\owen\Desktop' -ErrorAction SilentlyContinue | Select-Object Name,LastWriteTime | Format-Table -AutoSize | Out-String
