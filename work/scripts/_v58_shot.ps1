$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class Shot {
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool at);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint flags);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 public static string MinOthers(IntPtr keep){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     if(h==keep || !IsWindowVisible(h)) return true;
     var cls=new StringBuilder(64); GetClassName(h,cls,64); string c=cls.ToString();
     if(c=="ConsoleWindowClass" || c=="ApplicationFrameWindow" || c=="Windows.UI.Core.CoreWindow" || c=="QQSpeed"){ ShowWindow(h,6); sb.Append(c+" "); }
     return true; }, IntPtr.Zero);
   return sb.ToString();
 }
 public static string Front(IntPtr h){
   uint p; uint tid=GetWindowThreadProcessId(h,out p); uint cur=GetCurrentThreadId();
   AttachThreadInput(cur,tid,true);
   ShowWindow(h,9);
   SetWindowPos(h,(IntPtr)(-1),0,0,0,0,0x0001|0x0002|0x0040);
   BringWindowToTop(h);
   bool ok=SetForegroundWindow(h);
   AttachThreadInput(cur,tid,false);
   return "fg="+ok+" nowfg="+GetForegroundWindow().ToInt64();
 }
}
"@
[Shot]::SetProcessDPIAware() | Out-Null
$g=Get-Process GameApp | Sort-Object StartTime -Descending | Select-Object -First 1
$h=$g.MainWindowHandle
"pid=$($g.Id) hwnd=$($h.ToInt64())"
$m=[Shot]::MinOthers($h); "minimized: $m"
Start-Sleep -Milliseconds 200
"front: "+[Shot]::Front($h)
Start-Sleep -Milliseconds 700
$r=New-Object Shot+RECT
[Shot]::GetWindowRect($h,[ref]$r) | Out-Null
$w=$r.R-$r.L; $hh=$r.B-$r.T
"rect=$($r.L),$($r.T),$($r.R),$($r.B) size=${w}x${hh} fg=$([Shot]::GetForegroundWindow().ToInt64())"
$bmp=New-Object System.Drawing.Bitmap $w,$hh
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen($r.L,$r.T,0,0,(New-Object System.Drawing.Size $w,$hh))
$gr.Dispose()
$bmp.Save('C:\Windows\Temp\cap_game_now.png',[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_game_now.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_game_now.png' -Force
'cap copied'
