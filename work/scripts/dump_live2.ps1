$ErrorActionPreference='Continue'
$p=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if(-not $p){ "NO GameApp"; exit }
$out='C:\Games\QQSpeed\dumps\GameApp.exe.4512.live2.dmp'
"dumping pid=$($p.Id) wsMB=$([int]($p.WorkingSet64/1MB)) to $out now=$(Get-Date -Format 'HH:mm:ss.fff')"
$sw=[Diagnostics.Stopwatch]::StartNew()
$o=& '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\dumpproc.exe' $p.Id $out 2>&1 | Out-String
"dumpproc rc=$LASTEXITCODE dt=$([math]::Round($sw.Elapsed.TotalSeconds,1))s out=[$o]"
if(Test-Path $out){ "dump size=$((Get-Item $out).Length) mtime=$((Get-Item $out).LastWriteTime.ToString('HH:mm:ss'))" }
