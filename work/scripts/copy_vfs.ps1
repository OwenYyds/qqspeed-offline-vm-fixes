$ErrorActionPreference = 'Stop'
$log = '\\Mac\TXtrash\work\logs\copy_vfs.log'
function Log($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding UTF8 }
Log "=== copy_vfs start ==="
$gameRoot = Get-ChildItem '\\Mac\TXtrash' -Directory | Where-Object { $_.Name -like 'QQ*' } | Select-Object -First 1
$client = Get-ChildItem -LiteralPath $gameRoot.FullName -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'data.vfs') } | Select-Object -First 1
if (-not $client) { Log "client dir not found"; exit 1 }
Log ("client=" + $client.FullName)
$dst = Join-Path 'C:\Games\QQSpeed' $client.Name
New-Item -ItemType Directory -Path $dst -Force | Out-Null
$t0 = Get-Date
$argStr = '"' + $client.FullName + '" "' + $dst + '" *.vfs /MT:16 /NP /NFL /NDL /NJH /NC /NS /R:2 /W:2 /LOG+:"' + $log + '"'
Log ("args=" + $argStr)
$p = Start-Process -FilePath 'robocopy.exe' -ArgumentList $argStr -Wait -PassThru -WindowStyle Hidden
Log ("robocopy exit=" + $p.ExitCode + " elapsed=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1))
Log "=== copy_vfs end ==="
