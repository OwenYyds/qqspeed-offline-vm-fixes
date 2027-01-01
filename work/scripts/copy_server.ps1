$ErrorActionPreference = 'Stop'
$log = '\\Mac\TXtrash\work\logs\copy_server.log'
function Log($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding UTF8 }
Log "=== copy_server start ==="
$gameRoot = Get-ChildItem '\\Mac\TXtrash' -Directory | Where-Object { $_.Name -like 'QQ*' } | Select-Object -First 1
$srv = Join-Path $gameRoot.FullName '服务器'
if (-not (Test-Path -LiteralPath $srv)) { Log "server dir not found"; exit 1 }
$dst = 'C:\Games\QQSpeed\服务器'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
$t0 = Get-Date
$argStr = '"' + $srv + '" "' + $dst + '" /E /MT:16 /NP /NFL /NDL /NJH /NC /NS /R:2 /W:2 /LOG+:"' + $log + '"'
$p = Start-Process -FilePath 'robocopy.exe' -ArgumentList $argStr -Wait -PassThru -WindowStyle Hidden
Log ("robocopy exit=" + $p.ExitCode + " elapsed=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1))
Log "=== copy_server end ==="
