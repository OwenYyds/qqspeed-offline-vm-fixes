Add-Type -AssemblyName System.Windows.Forms
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
"screen=$($b.Width)x$($b.Height)"
$b2=[System.Windows.Forms.SystemInformation]::VirtualScreen
"virtual=$($b2.Width)x$($b2.Height)"
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CursorP { [StructLayout(LayoutKind.Sequential)] public struct PT { public int X; public int Y; } [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p); [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); }
"@
$p=New-Object CursorP+PT; [CursorP]::GetCursorPos([ref]$p) | Out-Null; "cursor=$($p.X),$($p.Y)"
[CursorP]::SetCursorPos(42,269) | Out-Null
Start-Sleep -Milliseconds 200
[CursorP]::GetCursorPos([ref]$p) | Out-Null; "cursor_after=$($p.X),$($p.Y)"
