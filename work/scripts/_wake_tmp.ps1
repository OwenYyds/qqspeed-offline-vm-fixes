Add-Type @"
using System; using System.Runtime.InteropServices;
public class Mv { [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p); [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i); public struct POINT{public int X;public int Y;} }
"@
$p = New-Object Mv+POINT
[Mv]::GetCursorPos([ref]$p) | Out-Null
"cursor before: $($p.X),$($p.Y) screen=$([Mv]::GetSystemMetrics(0))x$([Mv]::GetSystemMetrics(1))"
[Mv]::SetCursorPos($p.X+3, $p.Y+2) | Out-Null
Start-Sleep -Milliseconds 300
[Mv]::SetCursorPos($p.X, $p.Y) | Out-Null
"moved"
