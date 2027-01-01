[Console]::OutputEncoding=[Text.Encoding]::UTF8
$al='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($al,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$ms=New-Object IO.MemoryStream
$fs.CopyTo($ms); $fs.Close()
$t=[Text.Encoding]::UTF8.GetString($ms.ToArray())
$ls=$t -split "`r?`n"
Write-Output ("total lines=" + $ls.Count)
$conn = $ls | Where-Object { $_ -match 'CALL connect' }
Write-Output ("connect lines=" + $conn.Count)
$conn | Select-Object -Last 40 | ForEach-Object { Write-Output $_ }
Write-Output "=== sendto"
$st = $ls | Where-Object { $_ -match 'CALL sendto' }
Write-Output ("sendto lines=" + $st.Count)
$st | Select-Object -Last 20 | ForEach-Object { Write-Output $_ }
Write-Output "=== REDIRECT summary"
$ls | Where-Object { $_ -match 'REDIRECT' -and $_ -notmatch 'LdrLoadDll' } | ForEach-Object { if($_ -match 'caller=(\S+)'){ $matches[1] } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 20 | ForEach-Object { Write-Output ($_.Count.ToString() + " " + $_.Name) }
Write-Output "=== last 15 log lines"
$ls | Select-Object -Last 15 | ForEach-Object { Write-Output $_ }
