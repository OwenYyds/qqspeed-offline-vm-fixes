$tdir = 'C:\Games\QQSpeed\vtest'
$d = Join-Path $tdir 'version.dll'
$so = Join-Path $tdir 'vtrace3s.out'; $se = Join-Path $tdir 'vtrace3s.err'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vtrace3.exe' -Destination (Join-Path $tdir 'vtrace3.exe') -Force
Remove-Item $so,$se -ErrorAction SilentlyContinue
$p = Start-Process -FilePath (Join-Path $tdir 'vtrace3.exe') -ArgumentList ('--spoof --s0 --trap "' + $d + '"') -WorkingDirectory $tdir -RedirectStandardOutput $so -RedirectStandardError $se -PassThru
"started pid=$($p.Id)"
if(-not (Wait-Process -Id $p.Id -Timeout 30 -ErrorAction SilentlyContinue)){ try { $p.Kill() } catch {}; "killed after timeout" }
"exited=$($p.HasExited) code=$($p.ExitCode)"
"--- out (filtered) ---"
Get-Content $so | Select-String -Pattern 'CALL |HRE |LoadLibrary|PE map|done calls|FAULT|TRAP' | ForEach-Object { $_.Line }
