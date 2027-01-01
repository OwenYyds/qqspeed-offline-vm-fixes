Add-Type @"
using System; using System.Runtime.InteropServices;
public class WkW { [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e); }
"@
[WkW]::SetCursorPos(800,400); Start-Sleep -Milliseconds 200
[WkW]::mouse_event(1,5,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 200
[WkW]::mouse_event(1,0,5,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 200
"wake done"
