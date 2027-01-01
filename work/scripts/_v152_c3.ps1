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
    if ($len -gt 120000) { $fs.Seek($fs.Length-120000,'Begin') | Out-Null; $len=120000 }
    $buf=New-Object byte[] $len
    $r=0
    while ($r -lt $len) { $k=$fs.Read($buf,$r,$len-$r); if ($k -le 0) { break }; $r += $k }
  } finally { $fs.Close() }
  return $enc936.GetString($buf,0,$r)
}
function Report([long]$off,[string]$tag){
  $new = TailFrom $off
  $mids = @([regex]::Matches($new, 'RequestGameServer MsgID:(\d+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  "== $tag len=$($new.Length) mids=$($mids -join ',')"
  $keys = @('GotoUIScreen','点击上报','LoadLuaFile LuaDoFile file:\[res/uires/(createroom|roomsel|room)','CreateRoom','EnterRoom','RequestCreateRoom','CResponseCreateRoomPara','CResponseChangeOBStatePara','CResponseEnterRoomPara','NotifyGameBeginAsync','CNotifyRaceBeginPara','初始化物理车','初始化赛车','EnterPhyScene','LuaError','Assertion')
  $rx = ($keys -join '|')
  $ms = [regex]::Matches($new, "(?m)^.*($rx).*$")
  $n=0
  foreach ($m in $ms) { $s=$m.Value; if ($s.Length -gt 200) { $s=$s.Substring(0,200) }; $s; $n++; if ($n -ge 40) { break } }
}
Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and ($_.ProcessName -like '*服务器*' -or $_.ProcessName -like 'powershell*' -or $_.ProcessName -like 'WindowsTerminal*') } | ForEach-Object { [W32U]::ShowWindow($_.MainWindowHandle, 6) | Out-Null }
Start-Sleep -Milliseconds 400
"activate=" + [W32U]::Activate($h)
$L0 = (Get-Item $gl).Length
[W32U]::RealClick(210,122,$false); 'click 210,122 start-game'
$hit=$false
for ($k=1; $k -le 30; $k++) {
  Start-Sleep -Seconds 1
  $new = TailFrom $L0
  if ($new -match 'CNotifyRaceBeginPara|EnterPhyScene|初始化物理车|初始化赛车|GotoUIScreen race|LoadingBG') { $hit=$true; "hit at ${k}s"; break }
}
"hit=$hit"
Shot "v152f_1"
Start-Sleep -Seconds 3
Shot "v152f_2"
Report $L0 "after start click"
Start-Sleep -Seconds 4
Shot "v152f_3"
Start-Sleep -Seconds 5
Shot "v152f_4"
Report $L0 "after +12s"
$ah='C:\Windows\Temp\archhook.log'
if (Test-Path $ah) {
  foreach ($pat in @('PHYS151','PHYSLOOKUP','PHYSGET','KARTPHYS','LUA BRIDGE','KPSTATE','KPLOAD','KPREFRESH','MID551')) {
    $m = Select-String -Path $ah -Pattern $pat -SimpleMatch -ErrorAction SilentlyContinue
    "archhook $pat count=$(@($m).Count)"
  }
  '--- PHYS151 lines ---'
  Select-String -Path $ah -Pattern 'PHYS151' -SimpleMatch -ErrorAction SilentlyContinue | Select-Object -Last 12 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(240,$s.Length)) }
  '--- KPLOAD/KPSTATE/MID551/LUA BRIDGE lines ---'
  Select-String -Path $ah -Pattern 'KPLOAD|KPSTATE|KPREFRESH|MID551|LUA BRIDGE' -ErrorAction SilentlyContinue | Select-Object -Last 30 | ForEach-Object { $s=$_.Line; $s.Substring(0,[Math]::Min(240,$s.Length)) }
}
$gp.Refresh(); "gameapp alive=$(-not $gp.HasExited) ws=$([int]($gp.WorkingSet64/1MB))MB"
"=== end v152f $(Get-Date -Format 'HH:mm:ss') ==="
