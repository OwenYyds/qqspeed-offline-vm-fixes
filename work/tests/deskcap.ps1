$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Wake {
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  public static string Info() {
    var sb=new System.Text.StringBuilder(256); GetWindowText(GetForegroundWindow(), sb, 256);
    return "fg=["+sb.ToString()+"]";
  }
}
"@
try {
  [Wake]::SetCursorPos(640,300); Start-Sleep -Milliseconds 100
  [Wake]::mouse_event(1, 5, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100
  [Wake]::mouse_event(1, -5, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100
  [Wake]::keybd_event(0x7E,0,0,[UIntPtr]::Zero); [Wake]::keybd_event(0x7E,0,2,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 800
  $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save('C:\Windows\Temp\desktop_cap.png',[System.Drawing.Imaging.ImageFormat]::Png)
  Set-Content -LiteralPath 'C:\Windows\Temp\deskcap_out.txt' -Value ("session="+[System.Diagnostics.Process]::GetCurrentProcess().SessionId+" bounds="+$b.Width+"x"+$b.Height+" "+[Wake]::Info()) -Encoding UTF8
} catch {
  Set-Content -LiteralPath 'C:\Windows\Temp\deskcap_out.txt' -Value ("ERR "+$_.Exception.Message) -Encoding UTF8
}
