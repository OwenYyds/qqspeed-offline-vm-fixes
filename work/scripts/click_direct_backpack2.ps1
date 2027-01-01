$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CDirClick {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool at);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
}
"@
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$h=$g.MainWindowHandle;$r=New-Object CDirClick+RECT;[CDirClick]::GetWindowRect($h,[ref]$r)|Out-Null
# Direct screenshot is 960x600; yellow T-shirt button is at x~935,y~148.
$x=$r.L+935;$y=$r.T+155
$p=[uint32]0;$tid=[CDirClick]::GetWindowThreadProcessId($h,[ref]$p);$cur=[CDirClick]::GetCurrentThreadId();$att=[CDirClick]::AttachThreadInput($cur,$tid,$true);$fg=[CDirClick]::SetForegroundWindow($h);$ok=[CDirClick]::SetCursorPos($x,$y);Start-Sleep -Milliseconds 400
$pt=New-Object CDirClick+POINT;[CDirClick]::GetCursorPos([ref]$pt)|Out-Null
"pid=$($g.Id) rect=$($r.L),$($r.T),$($r.R),$($r.B) target=$x,$y cursor=$($pt.X),$($pt.Y) fgset=$fg ok=$ok"
[CDirClick]::mouse_event(1,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120;[CDirClick]::mouse_event(2,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120;[CDirClick]::mouse_event(4,0,0,0,[UIntPtr]::Zero);[CDirClick]::AttachThreadInput($cur,$tid,$false)
Start-Sleep -Seconds 6
