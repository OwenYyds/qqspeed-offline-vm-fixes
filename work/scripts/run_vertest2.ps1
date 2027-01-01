$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$dst = Join-Path $rel 'version.dll'
$out = 'C:\Windows\Temp\vertest2.out'
$err = 'C:\Windows\Temp\vertest2.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
$p = Start-Process -FilePath (Join-Path $host_share 'vertest2.exe') -ArgumentList ('"' + $dst + '"') -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
if(-not (Wait-Process -Id $p.Id -Timeout 20 -ErrorAction SilentlyContinue)){ try { $p.Kill() } catch {}; "killed after timeout" }
"exited=$($p.HasExited) code=$($p.ExitCode)"
"--- out ---"; if(Test-Path $out){ Get-Content $out -Raw }
"--- err ---"; if(Test-Path $err){ Get-Content $err -Raw }
