$ErrorActionPreference = 'Stop'
$out = '\\Mac\TXtrash\work\logs\verify_copy.log'
function Log($m) { Add-Content -LiteralPath $out -Value $m -Encoding UTF8 }
Set-Content -LiteralPath $out -Value ("=== verify start " + (Get-Date -Format 'HH:mm:ss') + " ===") -Encoding UTF8
$gameRoot = Get-ChildItem '\\Mac\TXtrash' -Directory | Where-Object { $_.Name -like 'QQ*' } | Select-Object -First 1
$src = Join-Path $gameRoot.FullName 'QQ飞车单机版'
$dst = 'C:\Games\QQSpeed\QQ飞车单机版'
if (-not (Test-Path -LiteralPath $src)) { Log "SRC NOT FOUND: $src"; exit 1 }
if (-not (Test-Path -LiteralPath $dst)) { Log "DST NOT FOUND: $dst"; exit 1 }
Log "src=$src"
Log "dst=$dst"
$t0 = Get-Date
$srcFiles = Get-ChildItem -LiteralPath $src -Recurse -File -Force
$srcMap = @{}
$srcBytes = 0L
foreach ($f in $srcFiles) { $rel = $f.FullName.Substring($src.Length + 1); $srcMap[$rel] = $f.Length; $srcBytes += $f.Length }
Log ("src files=" + $srcFiles.Count + " bytes=" + $srcBytes + " scan=" + [math]::Round(((Get-Date)-$t0).TotalSeconds,1) + "s")
$t1 = Get-Date
$dstFiles = Get-ChildItem -LiteralPath $dst -Recurse -File -Force
$dstBytes = 0L
$missing = 0; $sizeDiff = 0; $samples = @()
foreach ($f in $dstFiles) {
  $dstBytes += $f.Length
  $rel = $f.FullName.Substring($dst.Length + 1)
  if (-not $srcMap.ContainsKey($rel)) { $missing++; if ($samples.Count -lt 10) { $samples += "EXTRA_IN_DST: $rel" } }
  elseif ($srcMap[$rel] -ne $f.Length) { $sizeDiff++; if ($samples.Count -lt 10) { $samples += "SIZE_DIFF: $rel src=" + $srcMap[$rel] + " dst=" + $f.Length } }
}
$dstRel = @{}
foreach ($f in $dstFiles) { $dstRel[$f.FullName.Substring($dst.Length + 1)] = 1 }
$missingInDst = 0
foreach ($k in $srcMap.Keys) { if (-not $dstRel.ContainsKey($k)) { $missingInDst++; if ($samples.Count -lt 20) { $samples += "MISSING_IN_DST: $k" } } }
Log ("dst files=" + $dstFiles.Count + " bytes=" + $dstBytes + " scan=" + [math]::Round(((Get-Date)-$t1).TotalSeconds,1) + "s")
Log ("missingInDst=" + $missingInDst + " extraInDst=" + $missing + " sizeDiff=" + $sizeDiff)
foreach ($s in $samples) { Log $s }
foreach ($rel in @('Releasephysx27_64\version.dll','GameApp.exe','QQSpeedLauncher.exe','Releasephysx27_64\CefProcess109\libcef.dll','Releasephysx27_64\TGuard\TGuardBase.dll')) {
  $s = Join-Path $src $rel; $d = Join-Path $dst $rel
  if ((Test-Path -LiteralPath $s) -and (Test-Path -LiteralPath $d)) {
    $hs = (Get-FileHash -LiteralPath $s -Algorithm SHA256).Hash; $hd = (Get-FileHash -LiteralPath $d -Algorithm SHA256).Hash
    Log ("HASH " + $rel + " equal=" + ($hs -eq $hd) + " sha256=" + $hd)
  } else { Log ("HASH SKIP (missing) " + $rel + " src=" + (Test-Path -LiteralPath $s) + " dst=" + (Test-Path -LiteralPath $d)) }
}
Log ("=== verify end " + (Get-Date -Format 'HH:mm:ss') + " ===")
