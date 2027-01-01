Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WDiag {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int idx);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int attr, out int val, int size);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetDesktopWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  public struct RECT { public int L,T,R,B; }
  public static string Run(uint gpid) {
    string res=""; IntPtr fg=GetForegroundWindow(); res+="fg="+fg.ToInt64()+" desktop="+GetDesktopWindow().ToInt64()+" shell="+GetShellWindow().ToInt64()+"\n";
    EnumWindows((h,l)=>{
      var cb=new StringBuilder(128); GetClassName(h,cb,128);
      uint p; GetWindowThreadProcessId(h,out p);
      if(p==gpid && cb.ToString()=="GAMEAPP"){
        RECT r; GetWindowRect(h,out r);
        int cloak=-1; int hr=DwmGetWindowAttribute(h,14,out cloak,4);
        res+="hwnd="+h.ToInt64()+" vis="+IsWindowVisible(h)+" iconic="+IsIconic(h)+" zoomed="+IsZoomed(h)+" style=0x"+GetWindowLong(h,-16).ToString("X")+" ex=0x"+GetWindowLong(h,-20).ToString("X")+" rect="+r.L+","+r.T+","+r.R+","+r.B+" cloak="+cloak+" hr="+hr+"\n";
        ShowWindow(h,9);
        SetWindowPos(h,(IntPtr)(-1),0,0,1280,600,0x0040|0x0004|0x0001);
        SetForegroundWindow(h);
        res+="after setpos: vis="+IsWindowVisible(h)+" iconic="+IsIconic(h)+"\n";
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if($g){ [WDiag]::Run([uint32]$g.Id) } else { "no GameApp" }
