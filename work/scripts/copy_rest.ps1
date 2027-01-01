$ErrorActionPreference = 'Stop'
$log = '\\Mac\TXtrash\work\logs\copy_rest.log'
function Log($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $m) -Encoding UTF8 }
Log "=== copy_rest start ==="
$gameRoot = Get-ChildItem '\\Mac\TXtrash' -Directory | Where-Object { $_.Name -like 'QQ*' } | Select-Object -First 1
if (-not $gameRoot) { Log "game root not found"; exit 1 }
$dst = 'C:\Games\QQSpeed'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
$t0 = Get-Date
$argStr = '"' + $gameRoot.FullName + '" "' + $dst + '" /E /MT:16 /NP /NFL /NDL /NJH /NC /NS /R:2 /W:2 /XF *.qkdownloading /LOG+:"' + $log + '"'
Log ("args=" + $argStr)
$p = Start-Process -FilePath 'robocopy.exe' -ArgumentList $argStr -Wait -PassThru -WindowStyle Hidden
Log ("robocopy exit=" + $p.ExitCode + " elapsed=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1))
Log "=== copy_rest end ==="
