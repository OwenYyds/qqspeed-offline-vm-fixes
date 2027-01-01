$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WinProbe {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc lpEnumFunc, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr hWndParent, EnumProc lpEnumFunc, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr hWnd);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hWnd, uint cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static string Info(IntPtr h) {
    var sb = new StringBuilder(512); GetWindowText(h, sb, 512);
    var cb = new StringBuilder(256); GetClassName(h, cb, 256);
    uint pid; GetWindowThreadProcessId(h, out pid);
    RECT r; GetWindowRect(h, out r);
    return h.ToInt64()+" pid="+pid+" visible="+IsWindowVisible(h)+" enabled="+IsWindowEnabled(h)+" title=["+sb+"] class=["+cb+"] rect="+r.L+","+r.T+","+r.R+","+r.B+" owner="+GetWindow(h,4).ToInt64();
  }
  public static List<string> All() {
    var res = new List<string>();
    EnumWindows((h,l) => { uint pid; GetWindowThreadProcessId(h, out pid); if (pid==4256 || pid==732 || h==(IntPtr)1245970 || IsWindowVisible(h)) res.Add(Info(h)); return true; }, IntPtr.Zero);
    return res;
  }
  public static List<string> Children(IntPtr p) {
    var res = new List<string>();
    EnumChildWindows(p, (h,l) => { res.Add(Info(h)); return true; }, IntPtr.Zero);
    return res;
  }
}
"@
"foreground: " + [WinProbe]::Info([WinProbe]::GetForegroundWindow())
"=== windows (visible or pid 4256/732 or 1245970) ==="
foreach ($s in [WinProbe]::All()) { $s }
"=== children of 1245970 ==="
foreach ($s in [WinProbe]::Children([IntPtr]1245970)) { $s }
"=== children of 1377100 ==="
foreach ($s in [WinProbe]::Children([IntPtr]1377100)) { $s }
