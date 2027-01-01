Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WSplash {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public static string Run(uint gpid) {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(256); GetWindowText(h,sb,256); string t=sb.ToString();
      var cb=new StringBuilder(128); GetClassName(h,cb,128); string c=cb.ToString();
      uint p; GetWindowThreadProcessId(h,out p);
      if(c=="QQSpeed" && t.Contains("冲刺大闯关")){ bool ok=ShowWindow(h,0); res+="hide splash hwnd="+h.ToInt64()+" pid="+p+" ok="+ok+"; "; }
      if(p==gpid && c=="GAMEAPP"){ ShowWindow(h,5); BringWindowToTop(h); SetForegroundWindow(h); res+="show game hwnd="+h.ToInt64()+"; "; }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ [WSplash]::Run([uint32]$g.Id); Start-Sleep -Milliseconds 800; "GameApp pid=$($g.Id) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
