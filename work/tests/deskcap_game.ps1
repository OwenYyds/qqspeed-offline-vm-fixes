$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class GameCap {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  public static string Front(uint targetPid) {
    string res="";
    EnumWindows((h,l)=>{
      uint pid; GetWindowThreadProcessId(h,out pid);
      if(pid==targetPid) {
        var sb=new StringBuilder(256); GetWindowText(h,sb,256); var cb=new StringBuilder(64); GetClassName(h,cb,64);
        RECT r; GetWindowRect(h,out r);
        res += "WIN h="+h.ToInt64()+" vis="+IsWindowVisible(h)+" class=["+cb+"] title=["+sb+"] rect="+r.L+","+r.T+","+r.R+","+r.B+"\n";
        ShowWindow(h,5); ShowWindow(h,9); BringWindowToTop(h); SetForegroundWindow(h); SetWindowPos(h,(IntPtr)(-1),0,0,0,0,0x0003);
      }
      return true; }, IntPtr.Zero);
    var f=new StringBuilder(256); GetWindowText(GetForegroundWindow(),f,256);
    return res+"FG=["+f+"]\n";
  }
}
"@
try {
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  $info="no GameApp"
  if($gp){
    $info=[GameCap]::Front([uint32]$gp.Id)
    Start-Sleep -Milliseconds 1500
    $info += "FG2=["+([GameCap]::Front([uint32]$gp.Id) -split "`n" | Select-Object -Last 2 | Select-Object -First 1)+"]"
  }
  $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save('C:\Windows\Temp\game_desktop.png',[System.Drawing.Imaging.ImageFormat]::Png)
  Set-Content -LiteralPath 'C:\Windows\Temp\deskcap_game_out.txt' -Value $info -Encoding UTF8
} catch { Set-Content -LiteralPath 'C:\Windows\Temp\deskcap_game_out.txt' -Value ("ERR "+$_.Exception.Message) -Encoding UTF8 }
