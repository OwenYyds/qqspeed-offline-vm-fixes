Add-Type @"
using System; using System.Runtime.InteropServices;
public class FG140 {
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
$h = [IntPtr]983822
[FG140]::ShowWindow($h, 9) | Out-Null
[FG140]::BringWindowToTop($h) | Out-Null
$r = [FG140]::SetForegroundWindow($h)
"setfg=$r fg=" + [FG140]::GetForegroundWindow().ToInt64()
[FG140]::SetCursorPos(900,400) | Out-Null
[FG140]::mouse_event(1,3,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 500
[FG140]::mouse_event(1,0,3,0,[UIntPtr]::Zero)
"done"
