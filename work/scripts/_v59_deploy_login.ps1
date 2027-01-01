$ErrorActionPreference='Continue'
'=== v59 deploy + login ==='
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { "kill launcher pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new.dll' -Destination (Join-Path $rd 'libtcmalloc_minimal.dll') -Force
'installed archhook sha=' + (Get-FileHash (Join-Path $rd 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash
foreach($f in 'archhook.log','render.log','dbg.log','snap.log','d3dcap.log','game_plain.log','game.log'){ $p=Join-Path 'C:\Windows\Temp' $f; if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue} }
'server: ' + ((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "$($_.LocalPort)=$($_.OwningProcess)" }) -join ' ')
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 4
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClick3 {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool at);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
$x=888; $y=511
$ok=[CClick3]::SetCursorPos($x,$y); Start-Sleep -Milliseconds 400
$pt=New-Object CClick3+POINT; [CClick3]::GetCursorPos([ref]$pt) | Out-Null
"target=$x,$y cursor=$($pt.X),$($pt.Y) ok=$ok"
[CClick3]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 100
[CClick3]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
'--- procs after 20s ---'
Get-Process -Name GameApp,QQSpeedMonitor,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
'--- plain tail ---'
if(Test-Path 'C:\Windows\Temp\game_plain.log'){ Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 -Tail 6 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) } } else { 'no plain log' }
'--- key lines ---'
if(Test-Path 'C:\Windows\Temp\game_plain.log'){ Select-String -LiteralPath 'C:\Windows\Temp\game_plain.log' -Pattern 'ProcessLogin|FillChannel|LoginGame in startmenu|Login Start|RequestGameServer' -Encoding UTF8 | Select-Object -Last 10 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) } }
