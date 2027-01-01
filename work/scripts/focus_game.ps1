Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WFocus {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string Run(uint gpid) {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(256); GetWindowText(h,sb,256); string t=sb.ToString();
      var cb=new StringBuilder(128); GetClassName(h,cb,128); string c=cb.ToString();
      uint p; GetWindowThreadProcessId(h,out p);
      if(c=="ConsoleWindowClass" && t.Contains("在线人数")){ ShowWindow(h,6); res+="min console="+h.ToInt64()+"; "; }
      if(p==gpid && c=="GAMEAPP"){
        ShowWindow(h,5); ShowWindow(h,9);
        SetWindowPos(h,(IntPtr)(-1),0,0,0,0,0x0003);
        BringWindowToTop(h); SetForegroundWindow(h);
        res+="focus game="+h.ToInt64()+" vis="+IsWindowVisible(h)+"; ";
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ [WFocus]::Run([uint32]$g.Id); Start-Sleep -Milliseconds 800; "GameApp pid=$($g.Id) responding=$($g.Responding) title=[$($g.MainWindowTitle)]" } else { "no GameApp" }
