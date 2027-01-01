Add-Type @"
using System; using System.Runtime.InteropServices;
public class Wk140 {
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr e);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
[Wk140]::keybd_event(0x12,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 100; [Wk140]::keybd_event(0x12,0,2,[UIntPtr]::Zero)
[Wk140]::SetCursorPos(700,300); Start-Sleep -Milliseconds 150
[Wk140]::mouse_event(1,10,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 150
[Wk140]::mouse_event(1,0,10,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 150
[Wk140]::mouse_event(1,0xFFFFFFFF-9,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 150
[Wk140]::mouse_event(1,0,0xFFFFFFFF-9,0,[UIntPtr]::Zero)
"wake2 done fg=" + [Wk140]::GetForegroundWindow().ToInt64()
