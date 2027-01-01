Add-Type @"
using System; using System.Runtime.InteropServices;
public class DPIU { [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i); [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p); [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow(); [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X;public int Y;} }
"@
"sm0=" + [DPIU]::GetSystemMetrics(0) + " sm1=" + [DPIU]::GetSystemMetrics(1)
"dpi=" + [DPIU]::GetSystemMetrics(90) 2>$null
[void][DPIU]::SetCursorPos(1281,247); Start-Sleep -Milliseconds 200
$p=New-Object DPIU+POINT; [void][DPIU]::GetCursorPos([ref]$p); "cursor=" + $p.X + "," + $p.Y
$p2=New-Object DPIU+POINT; [void][DPIU]::GetCursorPos([ref]$p2); "cursor2=" + $p2.X + "," + $p2.Y
