$exe = 'C:\Games\QQSpeed\服务器\环境配置器.exe'
$log = 'C:\Windows\Temp\db_installer_headless.out'
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $exe
$psi.Arguments = '--run-headless'
$psi.WorkingDirectory = Split-Path -Parent $exe
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [Text.Encoding]::UTF8
$psi.StandardErrorEncoding = [Text.Encoding]::UTF8
$psi.CreateNoWindow = $true
$p = [System.Diagnostics.Process]::Start($psi)
$outTask = $p.StandardOutput.ReadToEndAsync()
$errTask = $p.StandardError.ReadToEndAsync()
$p.WaitForExit()
$out = $outTask.Result
$err = $errTask.Result
$content = "=== STDOUT ===`r`n" + $out + "`r`n=== STDERR ===`r`n" + $err + "`r`nEXIT=" + $p.ExitCode
Set-Content -Path $log -Value $content -Encoding UTF8
Copy-Item -Path $log -Destination '\\Mac\TXtrash\work\logs\db_installer_headless.out' -Force
