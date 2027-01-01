"=== cmdlines"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|QQSpeed|点这个|点我|tcpproxy' } | Select-Object ProcessId,ParentProcessId,Name,CreationDate,CommandLine | Format-List | Out-String
"=== archhook.log size/len"
$p='C:\Windows\Temp\archhook.log'
(Get-Item $p).Length
"=== REDIRECT caller counts"
Select-String -LiteralPath $p -Pattern 'CALL connect REDIRECT caller=(\S+)' -AllMatches | ForEach-Object { $_.Matches[0].Groups[1].Value } | Group-Object | Sort-Object Count -Descending | Select-Object Count,Name | Format-Table -AutoSize | Out-String
"=== non-redirect connect caller counts"
Select-String -LiteralPath $p -Pattern 'CALL connect caller=(\S+)' -AllMatches | ForEach-Object { $_.Matches[0].Groups[1].Value } | Group-Object | Sort-Object Count -Descending | Select-Object -First 15 Count,Name | Format-Table -AutoSize | Out-String
"=== REDIRECT lines (first 12 + last 12)"
$r = Select-String -LiteralPath $p -Pattern 'CALL connect REDIRECT caller='
$r | Select-Object -First 12 | ForEach-Object { $_.Line }
'...'
$r | Select-Object -Last 12 | ForEach-Object { $_.Line }
