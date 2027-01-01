$ErrorActionPreference='Continue'
$rel = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$tdir = 'C:\Games\QQSpeed\vtest'
New-Item -ItemType Directory -Path $tdir -Force | Out-Null
$src = 'C:\Games\QQSpeed\backup\version.dll.orig'
Copy-Item -LiteralPath $src -Destination (Join-Path $tdir 'version.dll') -Force
$vh = (Get-FileHash -LiteralPath (Join-Path $tdir 'version.dll') -Algorithm SHA256).Hash
"offline copy sha=$vh size=$((Get-Item (Join-Path $tdir 'version.dll')).Length)"
if($vh -eq '82BB1933F98A963677784D62F8B40C635C30B9A3D70280463868A8803E3A8CC3'){ "sha OK (offline version.dll)" } else { "sha MISMATCH" }
$out='C:\Windows\Temp\vtrace3.out'; $err='C:\Windows\Temp\vtrace3.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
Get-Process vtrace3,vtrace2 -ErrorAction SilentlyContinue | Stop-Process -Force
$argline = '--trap "' + (Join-Path $tdir 'version.dll') + '"'
"argline=[$argline]"
$p = Start-Process -FilePath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\vtrace3.exe' -ArgumentList $argline -WorkingDirectory $rel -RedirectStandardOutput $out -RedirectStandardError $err -PassThru -WindowStyle Hidden
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
if(-not $p.WaitForExit(20000)){ try { $p.Kill() } catch {}; "killed after timeout" } else { "exited code=$($p.ExitCode)" }
"out size=" + (Get-Item $out).Length
$lines = @(Get-Content -LiteralPath $out)
"HRE summary:"
$lines | Where-Object { $_ -match 'NtRaiseHardError|HRE param|LoadLibraryW ->|vtrace2 done|FAULT off' } | ForEach-Object { $_ }
"--- context around NtRaiseHardError ---"
$idx = -1
for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match 'NtRaiseHardError'){ $idx=$i; break } }
if($idx -ge 0){ $a=[Math]::Max(0,$idx-25); $b=[Math]::Min($lines.Count-1,$idx+10); $lines[$a..$b] | ForEach-Object { $_ } }
"--- err ---"
if(Test-Path $err){ Get-Content -Raw -LiteralPath $err }
Copy-Item -LiteralPath $out -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vtrace3.out' -Force
if(Test-Path $err){ Copy-Item -LiteralPath $err -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\vtrace3.err' -Force }
"copied outputs to evidence"
