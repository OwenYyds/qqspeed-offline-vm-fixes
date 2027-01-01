$d = Get-ChildItem -Path 'C:\Games\QQSpeed\*\bin\Logs' -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
$log = Get-ChildItem -LiteralPath $d.FullName -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$log | Select-Object FullName,Length,LastWriteTime | Format-List
$fs=[IO.File]::Open($log.FullName,'Open','Read','ReadWrite')
$sr=New-Object IO.StreamReader($fs,[Text.Encoding]::GetEncoding(936))
$t=$sr.ReadToEnd(); $sr.Close(); $fs.Close()
$lines = $t -split "`r?`n"
($lines | Select-Object -Last 30) -join "`n"
