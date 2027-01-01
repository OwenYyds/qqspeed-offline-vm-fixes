$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class W32S {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static IntPtr g_found=IntPtr.Zero; public static uint g_pid=0; public static string g_sub="";
  public static bool CB(IntPtr h, IntPtr l){ uint p; GetWindowThreadProcessId(h,out p);
    if(p==g_pid && IsWindowVisible(h)){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); if(sb.ToString().Contains(g_sub)){ g_found=h; return false; } } return true; }
  public static IntPtr Find(uint pid,string sub){ g_pid=pid; g_sub=sub; g_found=IntPtr.Zero; EnumWindows(new EnumProc(CB), IntPtr.Zero); return g_found; }
}
"@
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $h=[W32S]::Find([uint32]$gp.Id,"飞车")
  $r=New-Object W32S+RECT
  if ($h -ne [IntPtr]::Zero) { [W32S]::GetWindowRect($h,[ref]$r) | Out-Null }
  "GameApp pid=$($gp.Id) ws=$([int]($gp.WorkingSet64/1MB))MB responding=$($gp.Responding) hwnd=$($h.ToInt64()) rect=$($r.L),$($r.T),$($r.R),$($r.B) title=[$($gp.MainWindowTitle)]"
} else { 'GAMEAPP_NOT_RUNNING' }
'--- temp files ---'
Get-ChildItem C:\Windows\Temp -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '\.(log|bin|txt)$' } | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
'--- server logs ---'
Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
'--- game processes ---'
Get-Process | Where-Object { $_.ProcessName -like '*服务器*' -or $_.ProcessName -like '点这个*' -or $_.ProcessName -like 'GameApp*' } | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" }
'--- screenshot ---'
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save("C:\Windows\Temp\ui_v152_state.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
Copy-Item -LiteralPath "C:\Windows\Temp\ui_v152_state.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v152_state.png" -Force
'shot saved'
