$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$out = 'C:\Windows\Temp\vtrace2.out'; $err = 'C:\Windows\Temp\vtrace2.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
Get-Process vtrace2 -ErrorAction SilentlyContinue | Stop-Process -Force
$argsFile = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vtrace_args.txt'
$extra = ''
if(Test-Path $argsFile){ $extra = (Get-Content $argsFile -Raw).Trim() }
"extra=[$extra]"
$p = Start-Process -FilePath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vtrace2.exe' -ArgumentList $extra -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
if(-not $p.WaitForExit(20000)){ try { $p.Kill() } catch {}; "killed after timeout" } else { "exited code=$($p.ExitCode)" }
"--- tail ---"
if(Test-Path $out){ Get-Content $out | Select-Object -Last 45 }
