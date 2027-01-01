$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class CleanCap {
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
 public static string MinimizeOthers(IntPtr keep){
   var sb=new StringBuilder();
   EnumWindows((h,l)=>{
     if(h==keep || !IsWindowVisible(h)) return true;
     var cls=new StringBuilder(64); GetClassName(h,cls,64); string c=cls.ToString();
     if(c=="ConsoleWindowClass" || c=="ApplicationFrameWindow" || c=="Windows.UI.Core.CoreWindow" || c=="QQSpeed"){
       ShowWindow(h,6); sb.Append("min "+c+" "+h.ToInt64()+"; ");
     }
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
$g=Get-Process GameApp | Sort-Object StartTime -Descending | Select-Object -First 1
$h=$g.MainWindowHandle
"pid=$($g.Id) hwnd=$($h.ToInt64())"
[CleanCap]::MinimizeOthers($h)
Start-Sleep -Milliseconds 300
[CleanCap]::Front($h)
Start-Sleep -Milliseconds 900
$r=New-Object CleanCap+RECT
[CleanCap]::GetWindowRect($h,[ref]$r) | Out-Null
"rect=$($r.L),$($r.T),$($r.R),$($r.B) fg=$([CleanCap]::GetForegroundWindow().ToInt64())"
$w=$r.R-$r.L; $hh=$r.B-$r.T
$bmp=New-Object System.Drawing.Bitmap $w,$hh
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen($r.L,$r.T,0,0,(New-Object System.Drawing.Size $w,$hh))
$gr.Dispose()
$bmp.Save('C:\Windows\Temp\cap_game_now.png',[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\cap_game_now.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\cap_game_now.png' -Force
'cap copied'
