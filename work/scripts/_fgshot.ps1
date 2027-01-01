Add-Type @"
using System; using System.Runtime.InteropServices;
public class FG {
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
$p = Get-Process GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($p){
  $h = $p.MainWindowHandle
  [void][FG]::ShowWindow($h, 9)
  [void][FG]::BringWindowToTop($h)
  [void][FG]::SetForegroundWindow($h)
  Start-Sleep -Milliseconds 300
  [void][FG]::SetCursorPos(960,480)
  [FG]::mouse_event(1,3,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 200
  [FG]::mouse_event(1,0,3,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 500
  "fg now=" + [FG]::GetForegroundWindow() + " game=" + $h
} else { "no game" }
