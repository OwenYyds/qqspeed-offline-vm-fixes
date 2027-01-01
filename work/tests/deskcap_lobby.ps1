$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class LobbyCap {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x,int y,int cx,int cy,uint flags);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  public static string Top(uint targetPid) {
    string res="";
    EnumWindows((h,l)=>{
      uint pid; GetWindowThreadProcessId(h,out pid);
      if(pid==targetPid && IsWindowVisible(h)) {
        var cb=new StringBuilder(64); GetClassName(h,cb,64);
        res += "VIS h="+h.ToInt64()+" class=["+cb+"]\n";
        if(cb.ToString().ToUpper().Contains("GAMEAPP")) SetWindowPos(h,(IntPtr)(-1),0,0,0,0,0x0003);
      }
      return true; }, IntPtr.Zero);
    return res;
  }
}
"@
try {
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  $info="no GameApp"
  if($gp){ $info=[LobbyCap]::Top([uint32]$gp.Id); Start-Sleep -Milliseconds 1200 }
  $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save('C:\Windows\Temp\lobby_desktop.png',[System.Drawing.Imaging.ImageFormat]::Png)
  Set-Content -LiteralPath 'C:\Windows\Temp\lobby_out.txt' -Value $info -Encoding UTF8
} catch { Set-Content -LiteralPath 'C:\Windows\Temp\lobby_out.txt' -Value ("ERR "+$_.Exception.Message) -Encoding UTF8 }
