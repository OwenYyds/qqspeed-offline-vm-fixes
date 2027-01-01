$rx=2390; $ry=367; $wait=2500; $out='cap_after_bp2.png'
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class Clk {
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
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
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
 public static void Click(int x,int y){
   SetCursorPos(x,y);
   System.Threading.Thread.Sleep(150);
   mouse_event(0x0002,0,0,0,UIntPtr.Zero);
   System.Threading.Thread.Sleep(80);
   mouse_event(0x0004,0,0,0,UIntPtr.Zero);
 }
}
"@
[Clk]::SetProcessDPIAware() | Out-Null
$g=Get-Process GameApp | Sort-Object StartTime -Descending | Select-Object -First 1
if(-not $g){ 'no GameApp'; exit }
$h=$g.MainWindowHandle
"pid=$($g.Id) hwnd=$($h.ToInt64())"
$m=[Clk]::MinOthers($h); "minimized: $m"
Start-Sleep -Milliseconds 200
"front: "+[Clk]::Front($h)
Start-Sleep -Milliseconds 600
$r=New-Object Clk+RECT
[Clk]::GetWindowRect($h,[ref]$r) | Out-Null
$w=$r.R-$r.L; $hh=$r.B-$r.T
$px=$r.L+$rx; $py=$r.T+$ry
"rect=$($r.L),$($r.T),$($r.R),$($r.B) size=${w}x${hh} click=$px,$py"
[Clk]::Click($r.L + 15, $r.T + 15)
Start-Sleep -Milliseconds 500
"fgAfterActivate=$([Clk]::GetForegroundWindow().ToInt64())"
[Clk]::Click($px,$py)
Start-Sleep -Milliseconds $wait
"fgAfter=$([Clk]::GetForegroundWindow().ToInt64())"
$bmp=New-Object System.Drawing.Bitmap $w,$hh
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.CopyFromScreen($r.L,$r.T,0,0,(New-Object System.Drawing.Size $w,$hh))
$gr.Dispose()
$tmp="C:\Windows\Temp\$out"
$bmp.Save($tmp,[System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Copy-Item -LiteralPath $tmp -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$out" -Force
'clicked and copied'
