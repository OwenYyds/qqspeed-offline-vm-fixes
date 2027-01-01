$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClick9 {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
}
"@
$ok=[CClick9]::SetCursorPos(888,511); Start-Sleep -Milliseconds 400
$pt=New-Object CClick9+POINT; [CClick9]::GetCursorPos([ref]$pt) | Out-Null
"target=888,511 cursor=$($pt.X),$($pt.Y) ok=$ok"
[CClick9]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 80
[CClick9]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Seconds 6
Get-Process GameApp,QQSpeedMonitor,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB hwnd=$($_.MainWindowHandle) title=[$($_.MainWindowTitle)]" }
