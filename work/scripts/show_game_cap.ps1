Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WShow {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int cmd);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
 public static IntPtr Find(uint pid){ IntPtr f=IntPtr.Zero; EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); var c=new StringBuilder(64); GetClassName(h,c,64); if(p==pid&&c.ToString()=="GAMEAPP"){f=h;return false;} return true;},IntPtr.Zero); return f; }
}
"@
$g=Get-Process -Name GameApp | Sort-Object StartTime -Descending | Select-Object -First 1
$h=[WShow]::Find([uint32]$g.Id)
"pid=$($g.Id) hwnd=$($h.ToInt64()) visible=$([WShow]::IsWindowVisible($h)) responding=$($g.Responding)"
[WShow]::ShowWindow($h,9)|Out-Null; [WShow]::BringWindowToTop($h)|Out-Null; [WShow]::SetForegroundWindow($h)|Out-Null
Start-Sleep -Milliseconds 500
$bmp=New-Object System.Drawing.Bitmap 1280,600; $gr=[System.Drawing.Graphics]::FromImage($bmp); $gr.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 1280,600)); $gr.Dispose(); $bmp.Save('C:\Windows\Temp\cap_show.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); 'SHOW_CAP_OK'
