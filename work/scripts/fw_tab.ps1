$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Keys {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public static void Tap(byte vk) { keybd_event(vk, 0, 0, UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(vk, 0, 2, UIntPtr.Zero); }
}
"@
"fg before=" + [Keys]::GetForegroundWindow().ToInt64()
[Keys]::Tap(0x09)  # TAB
Start-Sleep -Milliseconds 800
"fg after tab=" + [Keys]::GetForegroundWindow().ToInt64()
