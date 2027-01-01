[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class W32U {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk,byte sc,uint f,UIntPtr e);
  public static bool Activate(IntPtr h){ SetForegroundWindow(h); System.Threading.Thread.Sleep(150);
    if(GetForegroundWindow()!=h){ keybd_event(0x12,0,0,UIntPtr.Zero); keybd_event(0x12,0,2,UIntPtr.Zero); System.Threading.Thread.Sleep(80); SetForegroundWindow(h); System.Threading.Thread.Sleep(150); }
    return GetForegroundWindow()==h; }
  public static void RealClick(int sx,int sy,bool dbl){ SetCursorPos(sx,sy); System.Threading.Thread.Sleep(80); mouse_event(2,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(70); mouse_event(4,0,0,0,UIntPtr.Zero);
    if(dbl){ System.Threading.Thread.Sleep(70); mouse_event(2,0,0,0,UIntPtr.Zero); System.Threading.Thread.Sleep(60); mouse_event(4,0,0,0,UIntPtr.Zero); } }
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X,Y; }
  public static IntPtr g_found=IntPtr.Zero; public static uint g_pid=0; public static string g_sub="";
  public static bool CB(IntPtr h, IntPtr l){ uint p; GetWindowThreadProcessId(h,out p);
    if(p==g_pid && IsWindowVisible(h)){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); if(sb.ToString().Contains(g_sub)){ g_found=h; return false; } } return true; }
  public static IntPtr Find(uint pid,string sub){ g_pid=pid; g_sub=sub; g_found=IntPtr.Zero; EnumWindows(new EnumProc(CB), IntPtr.Zero); return g_found; }
  public static void Click(IntPtr h,int sx,int sy){ POINT p; p.X=sx; p.Y=sy; ScreenToClient(h, ref p); IntPtr lp=(IntPtr)((p.Y<<16)|(p.X & 0xFFFF));
    PostMessage(h,0x0200,IntPtr.Zero,lp); System.Threading.Thread.Sleep(50); PostMessage(h,0x0201,(IntPtr)1,lp); System.Threading.Thread.Sleep(70); PostMessage(h,0x0202,IntPtr.Zero,lp); }
  public static void DClick(IntPtr h,int sx,int sy){ POINT p; p.X=sx; p.Y=sy; ScreenToClient(h, ref p); IntPtr lp=(IntPtr)((p.Y<<16)|(p.X & 0xFFFF));
    PostMessage(h,0x0200,IntPtr.Zero,lp); System.Threading.Thread.Sleep(40); PostMessage(h,0x0201,(IntPtr)1,lp); System.Threading.Thread.Sleep(50); PostMessage(h,0x0201,(IntPtr)1,lp); System.Threading.Thread.Sleep(50); PostMessage(h,0x0202,IntPtr.Zero,lp); }
}
"@
$c=[W32U]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [W32U]::ShowWindow($c,0) | Out-Null }
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { 'GAMEAPP_NOT_RUNNING'; exit }
$h = [W32U]::Find([uint32]$gp.Id, "飞车")
"gameapp pid=$($gp.Id) hwnd=$($h.ToInt64())"
function Shot([string]$name){
  $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $g.Dispose()
  $bmp.Save("C:\Windows\Temp\ui_$name.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Copy-Item -LiteralPath "C:\Windows\Temp\ui_$name.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$name.png" -Force
  "shot $name"
}
function LogTail([int]$n){
  try {
    $fs=[System.IO.File]::Open("C:\Windows\Temp\game_plain.log",'Open','Read','ReadWrite')
    $len=$fs.Length; $take=[Math]::Min([int64]$n,$len); $fs.Seek($len-$take,'Begin') | Out-Null
    $buf=New-Object byte[] $take; [void]$fs.Read($buf,0,$take); $fs.Close()
    return [System.Text.Encoding]::GetEncoding(936).GetString($buf)
  } catch { return "" }
}
$r=New-Object W32U+RECT; [W32U]::GetWindowRect($h,[ref]$r) | Out-Null; "rect0 $($r.L),$($r.T) $($r.R)x$($r.B)"
[W32U]::ShowWindow($h,3) | Out-Null; Start-Sleep -Milliseconds 1200
[W32U]::BringWindowToTop($h) | Out-Null; [W32U]::SetForegroundWindow($h) | Out-Null; Start-Sleep -Milliseconds 400
$act=[W32U]::Activate($h); "activate=$act"; Start-Sleep -Milliseconds 800
$t=LogTail 40000; $ls=@($t -split "`n" | Select-String "GotoUIScreen"); "cur=" + $(if($ls.Count){$ls[-1].ToString().Trim()}else{"(none)"})
Shot("v112_0")
if(-not ($ls.Count -and $ls[-1].ToString().Contains("roomsel"))){
  [W32U]::RealClick(100,60,$false); "click 100,60 $(Get-Date -Format 'HH:mm:ss')"; Start-Sleep -Milliseconds 3500; Shot("v112_1")
}
[W32U]::RealClick(300,60,$false); "click 300,60 $(Get-Date -Format 'HH:mm:ss')"; Start-Sleep -Milliseconds 2800; Shot("v112_2")
[W32U]::keybd_event(0x0D,0,0,[UIntPtr]::Zero); Start-Sleep -Milliseconds 80; [W32U]::keybd_event(0x0D,0,2,[UIntPtr]::Zero); "enter at $(Get-Date -Format 'HH:mm:ss')"; Start-Sleep -Milliseconds 1800; Shot("v112_3")
Start-Sleep -Milliseconds 2000; Shot("v112_3b")
Start-Sleep -Milliseconds 5000; Shot("v112_4")
$t=LogTail 80000; "afterOK: " + (($t -split "`n" | Select-String "GotoUIScreen|CResponseCreateRoomPara|EnterRoomTask|动作 激活|msgbox|MsgBox|StartGame" | Select-Object -Last 10 | ForEach-Object { $_.ToString().Trim() }) -join " | ")
"done $(Get-Date -Format 'HH:mm:ss')"
