[Console]::OutputEncoding=[Text.Encoding]::UTF8
$al='C:\Windows\Temp\archhook.log'
$fs=[IO.File]::Open($al,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$ms=New-Object IO.MemoryStream
$fs.CopyTo($ms); $fs.Close()
$t=[Text.Encoding]::UTF8.GetString($ms.ToArray())
$ls=$t -split "`r?`n"
$conn = $ls | Where-Object { $_ -match 'CALL connect' }
Write-Output "=== connect dst summary"
$conn | ForEach-Object { if($_ -match 'dst=(\S+)'){ $matches[1] } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 30 | ForEach-Object { Write-Output ($_.Count.ToString() + " " + $_.Name) }
Write-Output "=== non-beacon connect lines (last 40)"
$conn | Where-Object { $_ -notmatch 'beacon_sdk' } | Select-Object -Last 40 | ForEach-Object { Write-Output $_ }
Write-Output "=== connect caller summary"
$conn | ForEach-Object { if($_ -match 'caller=(\S+)'){ $matches[1] } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 20 | ForEach-Object { Write-Output ($_.Count.ToString() + " " + $_.Name) }
Write-Output "=== lines containing 27015"
$ls | Where-Object { $_ -match '27015' } | Select-Object -Last 30 | ForEach-Object { Write-Output $_ }
