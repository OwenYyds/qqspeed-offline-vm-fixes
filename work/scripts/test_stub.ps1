$ErrorActionPreference='Continue'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $gameDir 'Releasephysx27_64'
$tc = Join-Path $rel 'libtcmalloc_minimal.dll'
$orig = Join-Path $rel 'libtcmalloc_minimal.dll.orig'
$stub = 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_stub.dll'
"=== stop old ==="
Get-Process -Name '点这个 别乱点','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { "stopping pid=$($_.Id) $($_.ProcessName)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
"=== files ==="
"orig exists: " + (Test-Path -LiteralPath $orig)
if (Test-Path -LiteralPath $orig) {
  if (Test-Path -LiteralPath $tc) { "current tc size=" + (Get-Item -LiteralPath $tc).Length }
} else {
  $h = (Get-FileHash -LiteralPath $tc -Algorithm SHA256).Hash
  "tc sha256 before: $h size=" + (Get-Item -LiteralPath $tc).Length
  if ($h -eq 'A8B9A4AA66FA6A0AFC6EBC8AB8A7C6E7CC6C7D64B3E0A1F0E5B9B0E4E5A4C7D1' -or $true) { Rename-Item -LiteralPath $tc -NewName 'libtcmalloc_minimal.dll.orig' -Force; "renamed original -> .orig" }
}
Copy-Item -LiteralPath $stub -Destination $tc -Force
"tc sha256 after: " + (Get-FileHash -LiteralPath $tc -Algorithm SHA256).Hash + " size=" + (Get-Item -LiteralPath $tc).Length
"=== launch ==="
$t0 = Get-Date
$p = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launcher pid=$($p.Id) at $($t0.ToString('HH:mm:ss.fff'))"
$seen=$false; $gameStart=$null; $exitTime=$null; $nextSample=0; $sampleTimes=@(1.0,2.5,4,6,9,13,18,25)
for ($i=0; $i -lt 110; $i++) {
  Start-Sleep -Milliseconds 300
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  $el = ((Get-Date) - $t0).TotalSeconds
  if ($g -and -not $seen) { $seen=$true; $gameStart=Get-Date; "GameApp appeared pid=$($g.Id) at +$([math]::Round($el,1))s" }
  if ($g -and $seen -and $nextSample -lt $sampleTimes.Count -and $el -ge $sampleTimes[$nextSample]) {
    $names=@(); try { $names=@($g.Modules | ForEach-Object { $_.ModuleName }) } catch { $names=@("ERR: $($_.Exception.Message)") }
    "modules at +$([math]::Round($el,1))s count=$($names.Count): " + (($names | Where-Object { $_ -match 'version|Top-Kart|Network|GameAppBase|tcmalloc|d3d|physx|PhysX|dxgi|XInput|dinput|winmm|imm32|MySpeed|libcef|QQSpeed|Tencent|tgp|TesSafe|ACE|anticheat|BugReport|CrashReport|msvcr|vcruntime|d3d9|opengl|GLES|libEGL|libGLES|GameApp' }) -join ', ')
    $nextSample++
  }
  if (-not $g -and $seen) { $exitTime=Get-Date; "GameApp gone at +$([math]::Round($el,1))s (lifetime ~$([math]::Round(($exitTime-$gameStart).TotalSeconds,1))s)"; break }
}
if ($seen -and -not $exitTime) {
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) { "GameApp STILL ALIVE pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB))"; try { $names=@($g.Modules|%{$_.ModuleName}); "modules now count=$($names.Count): " + ($names -join ', ') } catch { "modules err: $($_.Exception.Message)" } }
}
"=== event log last 3 min ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 2 | ForEach-Object { $_.TimeCreated; ($_.Properties | ForEach-Object { $_.Value }) -join ' | ' }
"=== windows ==="
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
"=== dumps ==="
Get-ChildItem -Path 'C:\Games\QQSpeed\dumps' -Filter '*.dmp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
