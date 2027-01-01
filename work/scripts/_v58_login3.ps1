$ErrorActionPreference='Continue'
'=== v58 login3 ==='
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { "kill launcher pid=$($_.ProcessId)"; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 4
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClick2 {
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
$l = Get-Process -Name '点这个 别乱点' -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(-not $l){ 'launcher process gone after 4s' } else {
  $h=$l.MainWindowHandle
  $r=New-Object CClick2+RECT; [CClick2]::GetWindowRect($h,[ref]$r) | Out-Null
  "launcher pid=$($l.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) title=[$($l.MainWindowTitle)]"
  $x=$r.L+75; $y=$r.T+48
  $pidv=[uint32]0; $tid=[CClick2]::GetWindowThreadProcessId($h,[ref]$pidv); $cur=[CClick2]::GetCurrentThreadId()
  $att=[CClick2]::AttachThreadInput($cur,$tid,$true); $fg=[CClick2]::SetForegroundWindow($h); [CClick2]::SetFocus($h) | Out-Null
  $ok=[CClick2]::SetCursorPos($x,$y); Start-Sleep -Milliseconds 400
  $pt=New-Object CClick2+POINT; [CClick2]::GetCursorPos([ref]$pt) | Out-Null
  "target=$x,$y cursor=$($pt.X),$($pt.Y) fgset=$fg ok=$ok"
  [CClick2]::mouse_event(1,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 120
  [CClick2]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 120
  [CClick2]::mouse_event(4,0,0,0,[UIntPtr]::Zero); [CClick2]::AttachThreadInput($cur,$tid,$false)
}
Start-Sleep -Seconds 18
'--- procs after 18s ---'
Get-Process -Name GameApp,QQSpeedMonitor,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
'--- plain tail ---'
Get-Content 'C:\Windows\Temp\game_plain.log' -Encoding UTF8 -Tail 10 | ForEach-Object { $_.Substring(0,[Math]::Min(170,$_.Length)) }
'--- key lines ---'
Select-String -LiteralPath 'C:\Windows\Temp\game_plain.log' -Pattern 'ProcessLogin|GotoUIScreen|FillChannel|LoginGame in startmenu|Login Start' -Encoding UTF8 | Select-Object -Last 12 | ForEach-Object { $_.Line.Substring(0,[Math]::Min(170,$_.Line.Length)) }
