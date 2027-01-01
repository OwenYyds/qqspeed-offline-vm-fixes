Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WList {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static List<string> Vis() {
    var res=new List<string>();
    EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true;
      uint pid; GetWindowThreadProcessId(h,out pid); string pn=""; try{ pn=System.Diagnostics.Process.GetProcessById((int)pid).ProcessName; }catch{}
      var sb=new StringBuilder(512); GetWindowText(h,sb,512); var cb=new StringBuilder(256); GetClassName(h,cb,256);
      RECT r; GetWindowRect(h,out r);
      res.Add("pid="+pid+"("+pn+") hwnd="+h.ToInt64()+" title=["+sb+"] class=["+cb+"] rect="+r.L+","+r.T+","+r.R+","+r.B); return true; }, IntPtr.Zero);
    return res;
  }
}
"@
foreach($s in [WList]::Vis()){ $s }
"--- procs ---"
Get-Process -Name GameApp,QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) responding=$($_.Responding) cpu=$([math]::Round($_.CPU,1)) title=[$($_.MainWindowTitle)]" }
