Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-30)} -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'Application Error|Windows Error Reporting|Application Hang' } | ForEach-Object { "EVT $($_.TimeCreated.ToString('HH:mm:ss')) id=$($_.Id) prov=$($_.ProviderName): " + (($_.Message -replace "`r?`n",' ').Substring(0,[Math]::Min(420,$_.Message.Length))) }
"=== latest WER report ==="
$r = Get-ChildItem 'C:\ProgramData\Microsoft\Windows\WER\ReportArchive' -Directory -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
"dir: $($r.FullName) mtime=$($r.LastWriteTime.ToString('HH:mm:ss'))"
Get-Content (Join-Path $r.FullName 'Report.wer') -ErrorAction SilentlyContinue | Select-Object -First 45
