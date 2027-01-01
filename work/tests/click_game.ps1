$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WClick {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Click() {
    string res="";
    EnumWindows((h,l)=>{
      var sb=new StringBuilder(512); GetWindowText(h,sb,512);
      var cn=new StringBuilder(128); GetClassName(h,cn,128);
      string t=sb.ToString(), c=cn.ToString();
      if(IsWindowVisible(h) && (c.IndexOf("QQSpeed",StringComparison.OrdinalIgnoreCase)>=0 || t.Contains("登录") || t.Contains("飞车"))) {
        RECT wr; GetWindowRect(h,out wr);
        res += "WIN h="+h.ToInt64()+" class=["+c+"] title=["+t+"] rect="+wr.L+","+wr.T+","+wr.R+","+wr.B+"\n";
        SetForegroundWindow(h);
        EnumChildWindows(h,(ch,cl)=>{
          var x=new StringBuilder(256); GetWindowText(ch,x,256); var y=new StringBuilder(64); GetClassName(ch,y,64);
          string ct=x.ToString();
          RECT cr; GetWindowRect(ch,out cr);
          res += "  CH h="+ch.ToInt64()+" class=["+y+"] text=["+ct+"] vis="+IsWindowVisible(ch)+" rect="+cr.L+","+cr.T+","+cr.R+","+cr.B+"\n";
          if(IsWindowVisible(ch) && (ct.Contains("登录") || ct.Contains("开始游戏") || ct.Contains("进入游戏"))) {
            int cx=(cr.L+cr.R)/2, cy=(cr.T+cr.B)/2;
            SetCursorPos(cx,cy);
            System.Threading.Thread.Sleep(150);
            mouse_event(2,0,0,0,UIntPtr.Zero);
            System.Threading.Thread.Sleep(80);
            mouse_event(4,0,0,0,UIntPtr.Zero);
            res += "  MOUSE_CLICK at "+cx+","+cy+"\n";
            IntPtr rr=SendMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero);
            bool ok=PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero);
            res += "  BM_CLICK send="+rr+" post="+ok+"\n";
          }
          return true; }, IntPtr.Zero);
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
Set-Content -LiteralPath 'C:\Windows\Temp\click_out.txt' -Value ([WClick]::Click()) -Encoding UTF8
