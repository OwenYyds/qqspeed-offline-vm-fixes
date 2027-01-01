$vdir = 'C:\Games\QQSpeed\vtest'
$exe = Join-Path $vdir 'cpuidprobe.exe'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\cpuidprobe.exe' -Destination $exe -Force
$o = & $exe 2>&1 | Out-String
$o
$o | Out-File (Join-Path $vdir 'cpuidprobe.out') -Encoding utf8
