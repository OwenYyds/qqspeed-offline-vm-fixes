$RX=75; $RY=48; $Tag='click'
$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClick {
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
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$h=$g.MainWindowHandle
$r=New-Object CClick+RECT;[CClick]::GetWindowRect($h,[ref]$r)|Out-Null
$x=$r.L+$RX;$y=$r.T+$RY
$pidv=[uint32]0;$tid=[CClick]::GetWindowThreadProcessId($h,[ref]$pidv);$cur=[CClick]::GetCurrentThreadId()
$att=[CClick]::AttachThreadInput($cur,$tid,$true);$fg=[CClick]::SetForegroundWindow($h);[CClick]::SetFocus($h)|Out-Null
$ok=[CClick]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400
$pt=New-Object CClick+POINT;[CClick]::GetCursorPos([ref]$pt)|Out-Null
"pid=$($g.Id) rect=$($r.L),$($r.T),$($r.R),$($r.B) target=$x,$y cursor=$($pt.X),$($pt.Y) fgset=$fg ok=$ok"
[CClick]::mouse_event(1,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120
[CClick]::mouse_event(2,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120
[CClick]::mouse_event(4,0,0,0,[UIntPtr]::Zero);[CClick]::AttachThreadInput($cur,$tid,$false)
Start-Sleep -Seconds 3
& 'C:\Mac\Home\Downloads\PJs\TXtrash\work\scripts\cap_now.ps1'
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_pw.png' -Destination "\\Mac\Home\Downloads\PJs\\TXtrash\work\evidence\cap_v55_$Tag.png" -Force
"$Tag done"
