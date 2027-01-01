[Console]::OutputEncoding=[Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class W32F {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public delegate bool EnumProc2(IntPtr h, IntPtr l);
  public static IntPtr g_found = IntPtr.Zero; public static uint g_pid = 0; public static string g_sub = "";
  public static bool CB(IntPtr h, IntPtr l) {
    uint p; GetWindowThreadProcessId(h, out p);
    if (p == g_pid && IsWindowVisible(h)) {
      var sb = new StringBuilder(512); GetWindowText(h, sb, 512);
      var cn = new StringBuilder(128); GetClassName(h, cn, 128);
      if (sb.ToString().Contains(g_sub) && cn.ToString() != "IME" && !cn.ToString().Contains("IME")) { g_found = h; return false; }
    }
    return true;
  }
  public static IntPtr Find(uint pid, string sub) { g_pid = pid; g_sub = sub; g_found = IntPtr.Zero; EnumWindows(new EnumProc(CB), IntPtr.Zero); return g_found; }
}
"@
# hide own console
$c = [W32F]::GetConsoleWindow(); if ($c -ne [IntPtr]::Zero) { [W32F]::ShowWindow($c, 0) | Out-Null }
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { 'GameApp not running'; exit }
"gameapp pid=$($gp.Id) ws=$([int]($gp.WorkingSet64/1MB))MB"
$found = [W32F]::Find([uint32]$gp.Id, "飞车")
$sb = New-Object Text.StringBuilder 512; [W32F]::GetWindowText($found,$sb,512) | Out-Null; $title=$sb.ToString()
"target=$($found.ToInt64()) title=[$title]"
if ($found -ne [IntPtr]::Zero) {
  [W32F]::ShowWindow($found, 9) | Out-Null   # SW_RESTORE
  [W32F]::ShowWindow($found, 3) | Out-Null   # SW_MAXIMIZE
  [W32F]::BringWindowToTop($found) | Out-Null
  [W32F]::SetForegroundWindow($found) | Out-Null
  Start-Sleep -Milliseconds 1200
  $r = New-Object W32F+RECT; [W32F]::GetWindowRect($found, [ref]$r) | Out-Null
  "rect=$($r.L),$($r.T),$($r.R),$($r.B)"
}
Start-Sleep -Milliseconds 400
$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp=New-Object System.Drawing.Bitmap $b.Width,$b.Height
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save('C:\Windows\Temp\v79_front.png',[System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
Copy-Item -LiteralPath 'C:\Windows\Temp\v79_front.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v79_front.png' -Force
'saved front png'
# server log copy
$d='C:\Games\QQSpeed\服务器\bin\Logs'
$newest = Get-ChildItem -LiteralPath $d -File | Sort-Object LastWriteTime | Select-Object -Last 1
if($newest){
  $fs=[IO.File]::Open($newest.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite)
  $ms=New-Object IO.MemoryStream
  $fs.CopyTo($ms); $fs.Close()
  [IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\srvlog_v79_latest.bin',$ms.ToArray())
  "srvlog $($newest.Name) $($ms.Length) mtime=$($newest.LastWriteTime.ToString('HH:mm:ss'))"
}
