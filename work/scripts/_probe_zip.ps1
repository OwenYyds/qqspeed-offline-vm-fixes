$zip = 'C:\Windows\Temp\lua_dump_live.zip'
if (Test-Path -LiteralPath $zip) { $f=Get-Item -LiteralPath $zip; Write-Output "zip size=$($f.Length) mtime=$($f.LastWriteTime)" } else { Write-Output 'zip missing' }
Get-Process powershell -ErrorAction SilentlyContinue | Select-Object Id,StartTime,CPU | Format-Table -AutoSize | Out-String
