'=== PROBE1 ' + (Get-Date -Format 'HH:mm:ss')
Get-Process GameApp,QQSpeedMonitor,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)] start=$($_.StartTime.ToString('HH:mm:ss'))" }
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WEnum {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static string List() {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(256); GetWindowText(h,sb,256);
      var cn=new StringBuilder(64); GetClassName(h,cn,64);
      uint pid; GetWindowThreadProcessId(h, out pid);
      if(IsWindowVisible(h) && sb.Length>0) res += "win pid="+pid+" hwnd="+h.ToInt64()+" cls="+cn+" title="+sb+"\n";
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
[WEnum]::List()
