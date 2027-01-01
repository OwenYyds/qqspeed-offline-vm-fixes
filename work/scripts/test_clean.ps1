$ErrorActionPreference='Continue'
"=== time " + (Get-Date -Format 'HH:mm:ss') + " ==="
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$r64=Join-Path $gameDir 'Releasephysx27_64'
$shared='C:\Mac\Home\Downloads\PJs\TXtrash'
# stop old
Get-Process -Name 'GameApp','点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "stopping $($_.Name) pid=$($_.Id)"; try { Stop-Process -Id $_.Id -Force -ErrorAction Stop } catch {} }
Start-Sleep -Seconds 1
# restore original libtcmalloc
$tc=Join-Path $r64 'libtcmalloc_minimal.dll'
$tco=$tc+'.orig'
if (Test-Path -LiteralPath $tco) { Copy-Item -LiteralPath $tco -Destination $tc -Force; "restored libtcmalloc from .orig" }
# backup GameAppBase original once
$gb=Join-Path $r64 'GameAppBase.dll'; $gbb=$gb+'.bak'
if (-not (Test-Path -LiteralPath $gbb)) { Copy-Item -LiteralPath $gb -Destination $gbb -Force; "backed up GameAppBase.dll" }
Copy-Item -LiteralPath (Join-Path $shared 'work\tests\GameAppBase_tcstubx.dll') -Destination $gb -Force
Copy-Item -LiteralPath (Join-Path $shared 'work\tests\libtcmalloc_minimal_stub.dll') -Destination 'C:\Windows\System32\tcstubx.dll' -Force
"hash libtcmalloc: " + (Get-FileHash -Algorithm SHA256 -LiteralPath $tc).Hash
"hash GameAppBase:  " + (Get-FileHash -Algorithm SHA256 -LiteralPath $gb).Hash
"hash tcstubx(sys): " + (Get-FileHash -Algorithm SHA256 -LiteralPath 'C:\Windows\System32\tcstubx.dll').Hash
"server alive: " + [bool](Get-Process -Id 2452 -ErrorAction SilentlyContinue)
$launcher=Join-Path $gameDir '点这个 别乱点.exe'
$p=Start-Process -FilePath $launcher -WorkingDirectory $gameDir -PassThru
"launcher pid=$($p.Id) at " + (Get-Date -Format 'HH:mm:ss.fff')
$t0=Get-Date
foreach ($ms in 400,1100,2700,5000,9000,15000,25000) {
  while (((Get-Date)-$t0).TotalMilliseconds -lt $ms) { Start-Sleep -Milliseconds 100 }
  $g=Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) {
    $mods=@(); try { $mods=$g.Modules | ForEach-Object { $_.ModuleName } } catch {}
    $sel=$mods | Where-Object { $_ -match 'GameApp|tcmalloc|tcstubx|version|Top-Kart|Network|Aurora' }
    "+{0}ms GameApp pid={1} wsMB={2} threads={3} nmods={4} sel=[{5}]" -f $ms,$g.Id,[int]($g.WorkingSet64/1MB),$g.Threads.Count,$mods.Count,($sel -join ',')
  } else { "+${ms}ms GameApp not running" }
}
"--- Application errors/popups last 3 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Where-Object { $_.LevelDisplayName -eq 'Error' -or $_.ProviderName -eq 'Application Popup' } | Select-Object -First 6 TimeCreated,ProviderName,Id,Message | Format-List | Out-String
"--- windows ---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object Id,ProcessName,MainWindowTitle | Format-Table -AutoSize | Out-String
