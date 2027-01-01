$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class PWCap {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern IntPtr GetWindowDC(IntPtr h);
  [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  public static IntPtr Find(uint targetPid, out string info) {
    IntPtr found=IntPtr.Zero; string s="";
    EnumWindows((h,l)=>{
      uint pid; GetWindowThreadProcessId(h,out pid);
      if(pid==targetPid) {
        var cb=new StringBuilder(64); GetClassName(h,cb,64);
        var tb=new StringBuilder(512); GetWindowText(h,tb,512);
        RECT r; GetWindowRect(h,out r);
        s += "WIN h="+h.ToInt64()+" vis="+IsWindowVisible(h)+" class=["+cb+"] title=["+tb+"] rect="+r.L+","+r.T+","+r.R+","+r.B+"\n";
        if(IsWindowVisible(h) && cb.ToString().ToUpper().Contains("GAMEAPP")) found=h;
      }
      return true; }, IntPtr.Zero);
    info=s; return found;
  }
}
"@
try {
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  $info="no GameApp"; $h=[IntPtr]::Zero
  if($gp){ $h=[PWCap]::Find([uint32]$gp.Id,[ref]$info); [PWCap]::SetWindowPos($h,[IntPtr](-1),0,0,0,0,0x0003); Start-Sleep -Milliseconds 800 }
  if($h -ne [IntPtr]::Zero){
    $r=New-Object PWCap+RECT; [PWCap]::GetWindowRect($h,[ref]$r)|Out-Null
    $w=$r.R-$r.L; $hgt=$r.B-$r.T
    $bmp=New-Object System.Drawing.Bitmap $w,$hgt
    $g=[System.Drawing.Graphics]::FromImage($bmp)
    $hdc=$g.GetHdc()
    $ok1=[PWCap]::PrintWindow($h,$hdc,2)
    $g.ReleaseHdc($hdc)
    $bmp.Save('C:\Windows\Temp\game_printwindow.png',[System.Drawing.Imaging.ImageFormat]::Png)
    $info += "PW ok=$ok1 size=${w}x${hgt}\n"
  }
  $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp2=New-Object System.Drawing.Bitmap $b.Width,$b.Height
  $g2=[System.Drawing.Graphics]::FromImage($bmp2)
  $g2.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp2.Save('C:\Windows\Temp\lobby_desktop3.png',[System.Drawing.Imaging.ImageFormat]::Png)
  Set-Content -LiteralPath 'C:\Windows\Temp\print_out.txt' -Value $info -Encoding UTF8
} catch { Set-Content -LiteralPath 'C:\Windows\Temp\print_out.txt' -Value ("ERR "+$_.Exception.ToString()) -Encoding UTF8 }
