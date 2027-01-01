[Console]::OutputEncoding=[Text.Encoding]::UTF8
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$f = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime | Select-Object -Last 1
$fs=[IO.File]::Open($f.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
$ms=New-Object IO.MemoryStream
$fs.CopyTo($ms); $fs.Close()
$bytes=$ms.ToArray()
[IO.File]::WriteAllBytes('C:\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_now.bin',$bytes)
Write-Output ("copied " + $f.Name + " " + $bytes.Length)
Write-Output "=== gameapp details"
Get-CimInstance Win32_Process -Filter "Name='GameApp.exe'" | ForEach-Object { Write-Output ($_.ProcessId.ToString() + " ppid=" + $_.ParentProcessId + " " + $_.CommandLine) }
Write-Output "=== proc names with listen 27015"
$c = Get-NetTCPConnection -LocalPort 27015 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
if($c){ Get-CimInstance Win32_Process -Filter ("ProcessId=" + $c.OwningProcess) | ForEach-Object { Write-Output ($_.ProcessId.ToString() + " " + $_.Name + " " + $_.ExecutablePath + " cmd=" + $_.CommandLine) } }
