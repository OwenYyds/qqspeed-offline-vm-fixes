$ErrorActionPreference = 'Continue'
$cfg = 'C:\Games\QQSpeed\服务器\bin\Config\ASpeedConfig.yml'
$bak = $cfg + '.bak-openpoints'
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $cfg -Destination $bak -Force; 'backup -> ' + $bak }
$enc = [Text.Encoding]::GetEncoding(936)
$bytes = [IO.File]::ReadAllBytes($cfg)
$text = $enc.GetString($bytes)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "`r?`n"
$inPoints = $false
$changed = 0
for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i]
    if ($l -match '^Points\s*:') { $inPoints = $true; continue }
    if ($inPoints) {
        if ($l -match '^\S' -and $l -notmatch '^\s') { $inPoints = $false }
        elseif ($l -match '^(\s*OpenPoints\s*:\s*)1(\b.*)$') { $lines[$i] = ($l -replace '^(\s*OpenPoints\s*:\s*)1', '${1}0'); $changed++; 'patched line ' + ($i+1) + ' -> ' + $lines[$i] }
    }
}
if ($changed -gt 0) { [IO.File]::WriteAllBytes($cfg, $enc.GetBytes(($lines -join $nl))); 'written, changed=' + $changed } else { 'NO CHANGE (OpenPoints already 0 or not found)' }
# verify by dumping the Points block
$t2 = $enc.GetString([IO.File]::ReadAllBytes($cfg))
$ls = $t2 -split "`r?`n"
$p = ($ls | Select-String -Pattern '^Points\s*:' | Select-Object -First 1)
if ($p) { $st = $p.LineNumber - 1; for ($k = $st; $k -lt [Math]::Min($st + 12, $ls.Count); $k++) { 'CFG ' + ($k+1) + ': ' + $ls[$k] } }
'sha256=' + (Get-FileHash -LiteralPath $cfg -Algorithm SHA256).Hash
