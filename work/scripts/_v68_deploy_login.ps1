$ErrorActionPreference='Continue'
'=== v68lo deploy + login ==='
for($k=0;$k -lt 8;$k++){
  Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
  Start-Sleep -Milliseconds 800
  $left=@(Get-Process -Name GameApp -ErrorAction SilentlyContinue)
  "round $k left=$($left.Count)"
  if($left.Count -eq 0){ start-sleep -Milliseconds 1200; break }
  try { Stop-Process -Id 11328 -Force -ErrorAction SilentlyContinue } catch {}
}
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
$installed=$false
for($k=0;$k -lt 10;$k++){
  try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v68lo.dll',$dst,$true); $installed=$true; "copied at round $k"; break }
  catch { "copy retry $k : $($_.Exception.Message)"; Start-Sleep -Milliseconds 500 }
}
'installed=' + $installed + ' archhook sha=' + (Get-FileHash $dst -Algorithm SHA256).Hash
foreach($f in 'archhook.log','render.log','dbg.log','snap.log','d3dcap.log','game_plain.log','game.log'){ $p=Join-Path 'C:\Windows\Temp' $f; if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue} }
'server: ' + ((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "$($_.LocalPort)=$($_.OwningProcess)" }) -join ' ')
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 4
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClick4 {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
}
"@
$x=888; $y=511
$ok=[CClick4]::SetCursorPos($x,$y); Start-Sleep -Milliseconds 400
$pt=New-Object CClick4+POINT; [CClick4]::GetCursorPos([ref]$pt) | Out-Null
"target=$x,$y cursor=$($pt.X),$($pt.Y) ok=$ok"
[CClick4]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 100
[CClick4]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 25
'--- procs after 25s ---'
Get-Process -Name GameApp,QQSpeedMonitor,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
'--- plain tail ---'
if(Test-Path 'C:\Windows\Temp\game_plain.log'){ Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 -Tail 6 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) } } else { 'no plain log' }
'--- arch size ---'
if(Test-Path 'C:\Windows\Temp\archhook.log'){ $fi=Get-Item 'C:\Windows\Temp\archhook.log'; "size=$($fi.Length) mtime=$($fi.LastWriteTime.ToString('HH:mm:ss'))" }
'=== done ==='
