$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class ShirtBurst {
 public delegate bool EP(IntPtr h,IntPtr l);
 [StructLayout(LayoutKind.Sequential)] public struct POINT{public int X,Y;}
 [StructLayout(LayoutKind.Sequential)] public struct RECT{public int L,T,R,B;}
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f,int dx,int dy,uint d,UIntPtr e);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a,uint b,bool at);
 [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h,IntPtr dc,uint flags);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f,IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h,StringBuilder s,int n);
 public static IntPtr Find(uint pid){IntPtr f=IntPtr.Zero;EnumWindows((h,l)=>{uint p;GetWindowThreadProcessId(h,out p);var c=new StringBuilder(64);GetClassName(h,c,64);if(p==pid&&c.ToString()=="GAMEAPP"){f=h;return false;}return true;},IntPtr.Zero);return f;}
}
"@
function Shot([IntPtr]$h,[int]$w,[int]$ht,[string]$name){
 $bmp=New-Object System.Drawing.Bitmap $w,$ht;$gr=[System.Drawing.Graphics]::FromImage($bmp);$dc=$gr.GetHdc();$ok=[ShirtBurst]::PrintWindow($h,$dc,2);$gr.ReleaseHdc($dc);$gr.Dispose();$tmp="C:\Windows\Temp\$name.png";$bmp.Save($tmp,[System.Drawing.Imaging.ImageFormat]::Png);$bmp.Dispose();Copy-Item $tmp "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$name.png" -Force;"$name ok=$ok"
}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$h=[ShirtBurst]::Find([uint32]$g.Id);$r=New-Object ShirtBurst+RECT;[ShirtBurst]::GetWindowRect($h,[ref]$r)|Out-Null;$w=$r.R-$r.L;$ht=$r.B-$r.T
$x=$r.L+935;$y=$r.T+155;$p=[uint32]0;$tid=[ShirtBurst]::GetWindowThreadProcessId($h,[ref]$p);$cur=[ShirtBurst]::GetCurrentThreadId();[ShirtBurst]::AttachThreadInput($cur,$tid,$true)|Out-Null;[ShirtBurst]::SetForegroundWindow($h)|Out-Null;[ShirtBurst]::SetCursorPos($x,$y)|Out-Null;Start-Sleep -Milliseconds 300
"pid=$($g.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) click=$x,$y"
[ShirtBurst]::mouse_event(1,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120;[ShirtBurst]::mouse_event(2,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 180;[ShirtBurst]::mouse_event(4,0,0,0,[UIntPtr]::Zero);Start-Sleep -Milliseconds 120;[ShirtBurst]::AttachThreadInput($cur,$tid,$false)|Out-Null
Start-Sleep -Milliseconds 450;Shot $h $w $ht 'shirt2_t045'
Start-Sleep -Milliseconds 1000;Shot $h $w $ht 'shirt2_t145'
Start-Sleep -Milliseconds 2500;Shot $h $w $ht 'shirt2_t395'
