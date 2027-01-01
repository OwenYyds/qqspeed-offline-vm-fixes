$d='C:\Users\owen\Desktop\lua_dump'
Get-ChildItem $d -File | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-40) } | Sort-Object LastWriteTime -Descending | Select-Object -First 40 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 200
