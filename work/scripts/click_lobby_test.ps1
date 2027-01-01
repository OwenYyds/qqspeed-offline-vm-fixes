$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class MouseX {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool attach);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 public struct RECT{public int L,T,R,B;}
}
"@
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1
$h=$g.MainWindowHandle;$r=New-Object MouseX+RECT; [MouseX]::GetWindowRect($h,[ref]$r)|Out-Null
$cx=$r.L+[int](0.37*($r.R-$r.L)); $cy=$r.T+[int](0.09*($r.B-$r.T))
$pidv=[uint32]0;$tid=[MouseX]::GetWindowThreadProcessId($h,[ref]$pidv);$cur=[MouseX]::GetCurrentThreadId()
$att=[MouseX]::AttachThreadInput($cur,$tid,$true);$fg=[MouseX]::SetForegroundWindow($h);[MouseX]::SetFocus($h)|Out-Null
$ok=[MouseX]::SetCursorPos($cx,$cy); Start-Sleep -Milliseconds 400
$pt=New-Object MouseX+POINT; [MouseX]::GetCursorPos([ref]$pt)|Out-Null
"pid=$($g.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) target=$cx,$cy attach=$att fgset=$fg foreground=$([MouseX]::GetForegroundWindow().ToInt64()) cursor_set=$ok cursor=$($pt.X),$($pt.Y)"
[MouseX]::mouse_event(1,2,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 120
[MouseX]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 100
[MouseX]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
[MouseX]::AttachThreadInput($cur,$tid,$false)
Start-Sleep -Seconds 4
