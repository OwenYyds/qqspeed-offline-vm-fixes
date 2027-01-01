$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'
$dst = Join-Path $rel 'version.dll'
$out = 'C:\Windows\Temp\vdebug.out'
$err = 'C:\Windows\Temp\vdebug.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
$args = '"' + (Join-Path $host_share 'vertest.exe') + '" "' + $dst + '"'
"cmdline: vdebug.exe $args"
$p = Start-Process -FilePath (Join-Path $host_share 'vdebug.exe') -ArgumentList $args -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"vdebug pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
if(-not (Wait-Process -Id $p.Id -Timeout 30 -ErrorAction SilentlyContinue)){ try { $p.Kill() } catch {}; "killed after timeout" }
"exited=$($p.HasExited) code=$($p.ExitCode)"
"--- vdebug.out ---"
if(Test-Path $out){ Get-Content $out -Raw }
"--- vdebug.err ---"
if(Test-Path $err){ Get-Content $err -Raw }
