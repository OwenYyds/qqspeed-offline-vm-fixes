"--- archhook tail 40"
Get-Content C:\Windows\Temp\archhook.log -Tail 40 -Encoding UTF8
"--- dumps"
Get-ChildItem C:\Games\QQSpeed\dumps -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- WER last 5 min"
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-6)} -ErrorAction SilentlyContinue | Where-Object { $_.Id -in 1000,1001 } | Select-Object -First 4 TimeCreated,Id,Message | Format-List | Out-String
"--- ace_stub tail"
if(Test-Path C:\Windows\Temp\ace_stub.log){ Get-Content C:\Windows\Temp\ace_stub.log -Tail 15 -Encoding UTF8 }
