$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$dst = Join-Path $rel 'version.dll'
$out = 'C:\Windows\Temp\vtrace.out'
$err = 'C:\Windows\Temp\vtrace.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
$argline = '"' + $dst + '"'
$p = Start-Process -FilePath (Join-Path $host_share 'vtrace.exe') -ArgumentList $argline -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
$exited = $p.WaitForExit(20000)
if(-not $exited){ try { $p.Kill() } catch {}; "killed after timeout" } else { "exit code=$($p.ExitCode)" }
"--- out ---"; if(Test-Path $out){ Get-Content $out -Raw }
"--- err ---"; if(Test-Path $err){ Get-Content $err -Raw }
