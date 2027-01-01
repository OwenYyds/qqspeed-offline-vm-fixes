$ErrorActionPreference='Continue'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $gameDir 'Releasephysx27_64'
$tc = Join-Path $rel 'libtcmalloc_minimal.dll'
$stub = 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_stub2.dll'
"=== stop old ==="
Get-Process -Name '点这个 别乱点','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { "stopping pid=$($_.Id) $($_.ProcessName)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1
"=== copy stub2 ==="
Copy-Item -LiteralPath $stub -Destination $tc -Force
"tc sha256=" + (Get-FileHash -LiteralPath $tc -Algorithm SHA256).Hash + " size=" + (Get-Item -LiteralPath $tc).Length
"=== launch ==="
$t0 = Get-Date
$p = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launcher pid=$($p.Id) at $($t0.ToString('HH:mm:ss.fff'))"
$seen=$false; $gameStart=$null; $exitTime=$null; $nextSample=0; $sampleTimes=@(1.0,2.5,4,6,8,10,13,17,22,28,35,42)
$lastKey=''
for ($i=0; $i -lt 160; $i++) {
  Start-Sleep -Milliseconds 300
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  $el = ((Get-Date) - $t0).TotalSeconds
  if ($g -and -not $seen) { $seen=$true; $gameStart=Get-Date; "GameApp appeared pid=$($g.Id) at +$([math]::Round($el,1))s" }
  if ($g -and $seen -and $nextSample -lt $sampleTimes.Count -and $el -ge $sampleTimes[$nextSample]) {
    $names=@(); try { $names=@($g.Modules | ForEach-Object { $_.ModuleName }) } catch { $names=@("ERR: $($_.Exception.Message)") }
    "modules +$([math]::Round($el,1))s n=$($names.Count): " + (($names | Where-Object { $_ -match 'version|Top-Kart|Network|GameAppBase|tcmalloc|d3d|dxgi|PhysX|Nx|fmodex|tbb|libcurl|GCloud|CxImage|libcrypto|Aurora|TenKart|TenRpcs|TerSafe|TesSafe|Bug|MySpeed|QQSpeed' }) -join ', ')
    $nextSample++
  }
  if (-not $g -and $seen) { $exitTime=Get-Date; "GameApp gone at +$([math]::Round($el,1))s (lifetime ~$([math]::Round(($exitTime-$gameStart).TotalSeconds,1))s)"; break }
}
if ($seen -and -not $exitTime) {
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) { "GameApp STILL ALIVE pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count)"; try { $names=@($g.Modules|%{$_.ModuleName}); "modules now n=$($names.Count): " + ($names -join ', ') } catch { "modules err: $($_.Exception.Message)" } }
}
"=== event log last 3 min ==="
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 2 | ForEach-Object { $_.TimeCreated; ($_.Properties | ForEach-Object { $_.Value }) -join ' | ' }
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Application Popup'; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 3 | ForEach-Object { "POPUP " + $_.TimeCreated + ' ' + $_.Message }
"=== windows ==="
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
"=== dumps ==="
Get-ChildItem -Path 'C:\Games\QQSpeed\dumps' -Filter '*.dmp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 2 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
