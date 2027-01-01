$ErrorActionPreference='Continue'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$dumpDir = 'C:\Games\QQSpeed\dumps'
New-Item -ItemType Directory -Force -Path $dumpDir | Out-Null
# --- configure LocalDumps for GameApp.exe (full dump) ---
$key = 'HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\GameApp.exe'
New-Item -Path $key -Force | Out-Null
New-ItemProperty -Path $key -Name 'DumpFolder' -Value $dumpDir -PropertyType ExpandString -Force | Out-Null
New-ItemProperty -Path $key -Name 'DumpCount' -Value 5 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $key -Name 'DumpType' -Value 2 -PropertyType DWord -Force | Out-Null
"LocalDumps configured: $dumpDir"

# --- clean previous launcher/game processes ---
Get-Process -Name '点这个 别乱点','GameApp' -ErrorAction SilentlyContinue | ForEach-Object { "stopping pid=$($_.Id) $($_.ProcessName)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 1

# --- launch launcher ---
$t0 = Get-Date
$p = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"launcher started pid=$($p.Id) at $($t0.ToString('HH:mm:ss.fff'))"
$seen = $false
$gameStart = $null
$gamePid = $null
$moduleSnapshots = @{}
$sampleTimes = @(1.5, 3, 5, 8, 12, 18)
$nextSample = 0
$exitTime = $null
for ($i=0; $i -lt 140; $i++) {
  Start-Sleep -Milliseconds 300
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  $el = ((Get-Date) - $t0).TotalSeconds
  if ($g -and -not $seen) {
    $seen = $true; $gameStart = Get-Date; $gamePid = $g.Id
    "GameApp appeared pid=$($g.Id) at +$([math]::Round($el,1))s"
  }
  if ($g -and $seen -and $nextSample -lt $sampleTimes.Count -and $el -ge $sampleTimes[$nextSample]) {
    $names = @()
    try { $names = @($g.Modules | ForEach-Object { $_.ModuleName }) } catch { $names = @("ERR: $($_.Exception.Message)") }
    "modules at +$([math]::Round($el,1))s count=$($names.Count): " + (($names | Where-Object { $_ -match 'version|Top-Kart|Network|GameAppBase|tcmalloc|d3d|physx|PhysX|dxgi|XInput|dinput|winmm|imm32|MySpeed|libcef|QQSpeed|Tencent|tgp|TesSafe|ACE|anticheat|BugReport|CrashReport|msvcr|vcruntime|d3d9|opengl|GLES|libEGL|libGLES' }) -join ', ')
    $moduleSnapshots[[math]::Round($el,1)] = $names
    $nextSample++
  }
  if (-not $g -and $seen) {
    $exitTime = Get-Date
    "GameApp gone at +$([math]::Round($el,1))s (lifetime ~$([math]::Round(($exitTime-$gameStart).TotalSeconds,1))s)"
    break
  }
}
if ($seen -and $exitTime -eq $null) {
  $g = Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) { "GameApp STILL ALIVE at end of monitoring, pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB))"; try { $names=@($g.Modules|%{$_.ModuleName}); "modules now count=$($names.Count): " + ($names -join ', ') } catch { "modules err: $($_.Exception.Message)" } }
  else { "GameApp gone before final check" }
}
# --- check dump files ---
Start-Sleep -Seconds 3
"dumps:"
Get-ChildItem -Path $dumpDir -Filter '*.dmp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"processes:"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点|点我启动服务器' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"windows:"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | ForEach-Object { "pid=$($_.Id) proc=$($_.ProcessName) title=[$($_.MainWindowTitle)]" }
