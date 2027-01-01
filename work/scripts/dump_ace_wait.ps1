$ErrorActionPreference='SilentlyContinue'
$game='C:\Games\QQSpeed\QQ飞车单机版'
$rel=Join-Path $game 'Releasephysx27_64'
function Stop-All { Get-Process GameApp,ACE-Helper,ACE-Setup64,'点这个 别乱点' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; & sc.exe stop 'AntiCheatExpert Protection' | Out-Null; Start-Sleep -Milliseconds 300; Get-Process ACE-Service64 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue }
Stop-All
Copy-Item '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\libtcmalloc_minimal_full.dll' (Join-Path $rel 'libtcmalloc_minimal.dll') -Force
$cfg=@('spoof_wow64_2=1','spoof_features=1','spoof_reg=1','spoof_machineattrs=1','spoof_firmware=0')
[IO.File]::WriteAllLines('C:\Windows\Temp\archhook.cfg',$cfg,(New-Object Text.UTF8Encoding($false)))
Remove-Item C:\Windows\Temp\archhook.log,C:\Windows\Temp\aceproxy.log -Force -ErrorAction SilentlyContinue
Start-Process sc.exe -ArgumentList 'start','"AntiCheatExpert Protection"' -WindowStyle Hidden
Start-Sleep -Milliseconds 800
$p=Start-Process (Join-Path $game '点这个 别乱点.exe') -WorkingDirectory $game -PassThru
"launcher pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
for($i=0;$i -lt 30;$i++){
  Start-Sleep -Milliseconds 200
  $g=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if($g -and $i -ge 27){ break }
}
Start-Sleep -Milliseconds 2500
$g=Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){
  "GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) at $(Get-Date -Format HH:mm:ss.fff)"
  $d="C:\Games\QQSpeed\dumps\GameApp.exe.$($g.Id).acewait.dmp"
  Remove-Item $d -Force -ErrorAction SilentlyContinue
  $o = & '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\dumpproc.exe' $g.Id $d 2>&1
  "dumpout=$o exists=$(Test-Path $d) size=$((Get-Item $d -ErrorAction SilentlyContinue).Length)"
  Start-Sleep -Milliseconds 1500
  "after1.5s GameApp alive=$(!!(Get-Process -Id $g.Id -ErrorAction SilentlyContinue))"
} else { "no GameApp" }
Get-Process ACE-Service64,ACE-Helper,GameApp -ErrorAction SilentlyContinue | Select-Object Id,ProcessName,WorkingSet64 | Format-Table -AutoSize | Out-String
Get-WinEvent -FilterHashtable @{LogName='System';Id=26;StartTime=(Get-Date).AddMinutes(-1)} -MaxEvents 5 -ErrorAction SilentlyContinue | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm:ss')) $($_.Message)" }
Stop-All
