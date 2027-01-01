$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class CClickB {
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
}
"@
$ok=[CClickB]::SetCursorPos(1543,361); Start-Sleep -Milliseconds 300
$pt=New-Object CClickB+POINT; [CClickB]::GetCursorPos([ref]$pt) | Out-Null
"target=1543,361 cursor=$($pt.X),$($pt.Y) ok=$ok at $(Get-Date -Format 'HH:mm:ss')"
[CClickB]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 90
[CClickB]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
Start-Sleep -Milliseconds 1500
[CClickB]::mouse_event(2,0,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 90
[CClickB]::mouse_event(4,0,0,0,[UIntPtr]::Zero)
"clicked2 at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 2
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { "GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB responding=$($_.Responding)" }
