$ErrorActionPreference='Continue'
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
function Shot([string]$name){
  $bmp=New-Object System.Drawing.Bitmap 3840,1920
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
  $g.Dispose()
  $bmp.Save("C:\Windows\Temp\ui_$name.png",[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  Copy-Item -LiteralPath "C:\Windows\Temp\ui_$name.png" -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\$name.png" -Force
  "shot $name"
}
$gl = 'C:\Windows\Temp\game_plain.log'
$enc936 = [Text.Encoding]::GetEncoding(936)
function TailFrom([long]$off){
  if (-not (Test-Path $gl)) { return '' }
  $fs=[IO.File]::Open($gl,'Open','Read','ReadWrite')
  try {
    if ($off -lt 0) { $off = 0 }
    if ($off -gt $fs.Length) { $off = 0 }
    $fs.Seek($off,'Begin') | Out-Null
    $len=[int]($fs.Length - $off)
    if ($len -gt 200000) { $fs.Seek($fs.Length-200000,'Begin') | Out-Null; $len=200000 }
    $buf=New-Object byte[] $len
    $r=0
    while ($r -lt $len) { $k=$fs.Read($buf,$r,$len-$r); if ($k -le 0) { break }; $r += $k }
  } finally { $fs.Close() }
  return $enc936.GetString($buf,0,$r)
}
function WaitLog([long]$off,[string]$pat,[int]$secs){
  $w=0
  while ($w -lt $secs) {
    Start-Sleep -Seconds 1; $w++
    $t = TailFrom $off
    if ($t -match $pat) { return $w }
  }
  return -1
}
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $h = [W32U]::Find([uint32]$gp.Id, "飞车")
  "ui: gameapp pid=$($gp.Id) hwnd=$($h.ToInt64())"
  Add-Type @"
using System; using System.Runtime.InteropServices;
public class WMove { [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool repaint); [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r); [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; } }
"@
  [WMove]::MoveWindow($h, 0, 0, 1920, 960, $true); Start-Sleep -Milliseconds 1200; $rr=New-Object WMove+RECT; [WMove]::GetWindowRect($h,[ref]$rr) | Out-Null; "moved rect=$($rr.L),$($rr.T),$($rr.R),$($rr.B)"
  Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and ($_.ProcessName -like '*服务器*' -or $_.ProcessName -like 'powershell*' -or $_.ProcessName -like 'WindowsTerminal*') } | ForEach-Object { [W32U]::ShowWindow($_.MainWindowHandle, 6) | Out-Null }
  Start-Sleep -Milliseconds 500
  "activate=" + [W32U]::Activate($h)
  Shot "v162_s0"
  [W32U]::RealClick(1271,246,$false); 'click 1271,246 popup-close'; Start-Sleep -Milliseconds 1800
  $Lpre = (Get-Item $gl).Length
  [W32U]::RealClick(512,147,$false); 'click 512,147 nav-tab'
  $w = WaitLog $Lpre 'GotoUIScreen HyperSpaceJumboPreScreen' 30
  "page-ready wait=${w}s"
  Start-Sleep -Seconds 3
  "activate2=" + [W32U]::Activate($h)
  Shot "v162_s1"
  $L1 = (Get-Item $gl).Length
  [W32U]::RealClick(253,357,$false); 'click 253,357 create-room'
  $w = WaitLog $L1 'TimerChallenge2ndCreateRoom|CreateRoomDlg|CRequestCreateRoom' 12
  "createroom-dialog wait=${w}s"
  Start-Sleep -Seconds 2
  Shot "v162_s2"
  $L2 = (Get-Item $gl).Length
  [W32U]::RealClick(896,588,$false); 'click 896,588 confirm'
  $w = WaitLog $L2 'GotoUIScreen room' 30
  "room-ready wait=${w}s"
  Start-Sleep -Seconds 4
  Shot "v162_s3"
  $L3 = (Get-Item $gl).Length
  [W32U]::RealClick(210,122,$false); 'click 210,122 start-game'
  $w = WaitLog $L3 'NotifyGameBeginAsync|CNotifyRaceBeginPara' 45
  "race-start wait=${w}s"
  Start-Sleep -Seconds 15; Shot "v162_s4"
  Start-Sleep -Seconds 15; Shot "v162_s5"
  Start-Sleep -Seconds 10
  $gp.Refresh(); "gameapp alive=$(-not $gp.HasExited) ws=$([int]($gp.WorkingSet64/1MB))MB"
  foreach ($pat in @('GETNXNPC','NXNPC-SETUP','SETA ILEV','NX CREATE PLAYER','PHYSLOOKUP','PHYS156','PHYS162','KARTID-SET','KP162','KARTPHYS')) {
    $m = Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern $pat -SimpleMatch -ErrorAction SilentlyContinue
    "archhook $pat count=$(@($m).Count)"
    if ($m -and $pat -ne 'OUT159') { @($m | Select-Object -First 6) | ForEach-Object { $s=$_.Line; $s.Substring(0, [Math]::Min(300, $s.Length)) } }
  }
  $g2 = @(Get-Content -LiteralPath $gl -Encoding Default -ErrorAction SilentlyContinue)
  $g3 = @($g2 | Select-String -Pattern 'EnterPhyScene|初始化物理车|初始化赛车|InitTecentCar|GotoUIScreen|CNotifyRaceBeginPara' | Select-Object -Last 12)
  "game tail markers=$($g3.Count)"
  $g3 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(240,$s.Length)) }
}

'--- recent app crash events ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 3 -ErrorAction SilentlyContinue | ForEach-Object { $m = ($_.Message -replace "`r?`n",' '); $m.Substring(0, [Math]::Min(220, $m.Length)) }
'--- log sizes ---'
Get-Item C:\Windows\Temp\archhook.log,C:\Windows\Temp\game_plain.log,C:\Windows\Temp\render.log,C:\Windows\Temp\dbg.log -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) {
    try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v162_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message }
  }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "newest srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v162_srvlog.bin' -Force; 'copied srvlog' } catch { 'copy srvlog fail: ' + $_.Exception.Message } }
"=== end v162 run $(Get-Date -Format 'HH:mm:ss') ==="

