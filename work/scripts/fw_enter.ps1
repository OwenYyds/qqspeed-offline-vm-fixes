$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Keys2 {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public static void Tap(byte vk) { keybd_event(vk, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(80); keybd_event(vk, 0, 2, UIntPtr.Zero); }
}
"@
"fg before=" + [Keys2]::GetForegroundWindow().ToInt64()
[Keys2]::Tap(0x0D)
Start-Sleep -Seconds 2
"fg after enter=" + [Keys2]::GetForegroundWindow().ToInt64()
