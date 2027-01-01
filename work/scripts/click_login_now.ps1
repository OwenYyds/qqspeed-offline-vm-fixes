Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WLogin {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Click() {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(256); GetWindowText(h,sb,256);
      if(sb.ToString()=="登录器"){
        EnumChildWindows(h,(ch,cl)=>{ var x=new StringBuilder(128); GetWindowText(ch,x,128); var y=new StringBuilder(64); GetClassName(ch,y,64); if(y.ToString()=="Button" && x.ToString()=="登录"){ bool ok=PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); res += "login hwnd="+ch.ToInt64()+" ok="+ok+"; "; } return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
"clicked: " + [WLogin]::Click()
Start-Sleep -Seconds 4
Get-Process -Name GameApp,QQSpeedMonitor,点这个* -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
