$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class W32E {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte sc,uint f,UIntPtr e);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static bool Activate(IntPtr h){ SetForegroundWindow(h); System.Threading.Thread.Sleep(200);
    if(GetForegroundWindow()!=h){ keybd_event(0x12,0,0,UIntPtr.Zero); keybd_event(0x12,0,2,UIntPtr.Zero); System.Threading.Thread.Sleep(100); SetForegroundWindow(h); System.Threading.Thread.Sleep(200); }
    return GetForegroundWindow()==h; }
  public static void RealClick(int sx,int sy){ SetCursorPos(sx,sy); System.Threading.Thread.Sleep(80); mouse_event(2,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(70); mouse_event(4,0,0,0,UIntPtr.Zero); }
  public static void Key(byte vk){ keybd_event(vk,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(vk,0,2,UIntPtr.Zero); }
  public static IntPtr g_found=IntPtr.Zero; public static uint g_pid=0;
  public static bool CB(IntPtr h, IntPtr l){ uint p; GetWindowThreadProcessId(h,out p);
    if(p==g_pid && IsWindowVisible(h)){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); if(sb.ToString().Contains("飞车")){ g_found=h; return false; } } return true; }
  public static IntPtr Find(uint pid){ g_pid=pid; g_found=IntPtr.Zero; EnumWindows(new EnumProc(CB), IntPtr.Zero); return g_found; }
}
"@
function Shot([string]$name){
  $bmp=New-Object System.Drawing.Bitmap 3840,1920
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
  $g.Dispose()
  $bmp.Save("C:\Windows\Temp\ui_$name.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Copy-Item -LiteralPath "C:\Windows\Temp\ui_$name.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$name.png" -Force
  "shot $name"
}
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { "NO GAMEAPP"; exit }
$h = [W32E]::Find([uint32]$gp.Id)
$r = New-Object W32E+RECT; [W32E]::GetWindowRect($h, [ref]$r) | Out-Null
"gameapp pid=$($gp.Id) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B)"
"activate=" + [W32E]::Activate($h)
Start-Sleep -Milliseconds 500
Shot "v163_esc0"
[W32E]::Key(0x1B); 'sent ESC'
Start-Sleep -Milliseconds 1500
Shot "v163_esc1"
$gl='C:\Windows\Temp\game_plain.log'
$enc936=[Text.Encoding]::GetEncoding(936)
$fs=[IO.File]::Open($gl,'Open','Read','ReadWrite')
$len=[int][Math]::Min(4000,$fs.Length); $fs.Seek(-$len,'End')|Out-Null; $b=New-Object byte[] $len; $fs.Read($b,0,$len)|Out-Null; $fs.Close()
$t=$enc936.GetString($b)
$lines = $t -split "`r`n" | Where-Object { $_.Length -gt 0 } | Select-Object -Last 12
$lines | ForEach-Object { $_.Substring(0,[Math]::Min(200,$_.Length)) }
