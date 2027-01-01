$ErrorActionPreference = 'Stop'
$cfgDir = 'C:\Games\QQSpeed\服务器\bin\Config'
$cfg = Join-Path $cfgDir 'ASpeedConfig.yml'
$bak = Join-Path $cfgDir 'ASpeedConfig.yml.bak-tcplimit'
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $cfg -Destination $bak }
$enc = [Text.Encoding]::GetEncoding(936)
$bytes = [IO.File]::ReadAllBytes($cfg)
$text = $enc.GetString($bytes)
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "`r?`n"
$idx = -1
for ($i=0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^\s*tcpLimit:') { $idx = $i; break } }
Write-Output ("tcpLimit line index: " + $idx + " :: " + $lines[$idx])
$onIdx = -1
for ($i=$idx+1; $i -lt $lines.Count -and $i -lt $idx+8; $i++) {
  if ($lines[$i] -match '^\s*on:\s*(\d)') { $onIdx = $i; break }
}
Write-Output ("tcpLimit.on line index: " + $onIdx + " :: " + $lines[$onIdx])
if ($onIdx -ge 0) {
  $lines[$onIdx] = [regex]::Replace($lines[$onIdx], '^(\s*on:\s*)1', '${1}0')
  $newText = $lines -join $nl
  $out = $enc.GetBytes($newText)
  [IO.File]::WriteAllBytes($cfg, $out)
  Write-Output ("new line: " + $lines[$onIdx])
}
Write-Output "=== verify ==="
$v = $enc.GetString([IO.File]::ReadAllBytes($cfg)) -split "`r?`n"
for ($i=$idx; $i -lt $idx+6; $i++) { Write-Output $v[$i] }
Write-Output ("bak exists: " + (Test-Path -LiteralPath $bak) + " size=" + (Get-Item -LiteralPath $bak).Length)
Write-Output ("cfg size=" + (Get-Item -LiteralPath $cfg).Length)
