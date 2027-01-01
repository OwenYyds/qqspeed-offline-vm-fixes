$ErrorActionPreference='Continue'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "kill stale GameApp pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-Process | Where-Object { $_.ProcessName -like '点这个*' -or $_.ProcessName -like '点我启动服务器*' -or $_.ProcessName -like 'QQSpeedMonitor*' -or $_.ProcessName -like 'QQSpeedChatBrowser*' } | ForEach-Object { "kill stale $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3
'--- patch config.yml SyncTime -> 30000 ---'
$sd = 'C:\Games\QQSpeed\服务器\bin'
$cfg = Join-Path $sd 'Config\config.yml'
$bak = $cfg + '.bak_synctime'
if (-not (Test-Path $bak)) { Copy-Item -LiteralPath $cfg -Destination $bak -Force; 'backup config.yml -> bak_synctime' }
$enc=[Text.Encoding]::GetEncoding(936)
$text=$enc.GetString([IO.File]::ReadAllBytes($cfg))
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "`r?`n"
$found=$false
for ($i=0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^\s*SyncTime\s*:') { $lines[$i] = 'SyncTime: 30000 #patched for slow VM loading'; $found=$true; "SyncTime line $i -> " + $lines[$i] } }
if ($found) { [IO.File]::WriteAllBytes($cfg, $enc.GetBytes(($lines -join $nl))) } else { 'SyncTime key NOT FOUND' }

'--- restore ASpeedConfig.yml mode28346 -> 1 (original) ---'
$ac = Join-Path $sd 'Config\ASpeedConfig.yml'
$abytes=[IO.File]::ReadAllBytes($ac)
$atext=$enc.GetString($abytes)
$anl = if ($atext.Contains("`r`n")) { "`r`n" } else { "`n" }
$alines = $atext -split "`r?`n"
for ($i=0; $i -lt $alines.Count; $i++) { if ($alines[$i] -match '^\s*mode28346\s*:') { $alines[$i] = '  mode28346: 1 ##1'; "mode28346 line $i -> " + $alines[$i] } }
[IO.File]::WriteAllBytes($ac, $enc.GetBytes(($alines -join $anl)))

'--- start server ---'
$sp = Start-Process -FilePath (Join-Path $sd '点我启动服务器 别乱点.exe') -WorkingDirectory $sd -PassThru
"server start pid=$($sp.Id) at $(Get-Date -Format 'HH:mm:ss')"
$listen=$false
for ($i=0; $i -lt 18; $i++) { Start-Sleep -Seconds 5; $ns = netstat -ano | Select-String ':27015.*LISTENING'; if ($ns) { $listen=$true; "27015 listening after $(($i+1)*5)s: " + ($ns | Select-Object -First 1).ToString(); break } }
if (-not $listen) { 'WARN 27015 not listening after 90s' }
'=== v151 (SyncTime=30000) deploy + launch ==='
foreach ($f in 'archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin') { $p="C:\Windows\Temp\$f"; try { Remove-Item -LiteralPath $p -Force -ErrorAction Stop; "removed $f" } catch { "rm $f : " + $_.Exception.Message } }
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v151.dll',$dst,$true); 'copied v151dll' } catch { 'copy fail: ' + $_.Exception.Message }
try { Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\win0074.bin' -Destination 'C:\Games\QQSpeed\vtest\win0074.bin' -Force; 'copied win0074.bin len=' + (Get-Item 'C:\Games\QQSpeed\vtest\win0074.bin').Length } catch { 'copy win0074 fail: ' + $_.Exception.Message }
try { Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v86exp_expanded_msg100.bin' -Destination 'C:\Games\QQSpeed\vtest\blob_plain.bin' -Force; 'copied blob_plain.bin len=' + (Get-Item 'C:\Games\QQSpeed\vtest\blob_plain.bin').Length } catch { 'copy blob_plain fail: ' + $_.Exception.Message }
'installed sha=' + (Get-FileHash $dst -Algorithm SHA256).Hash
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64())" }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WLogin75 {
 public delegate bool EP(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumWindows(EP f, IntPtr l);
 [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EP f, IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool SetWindowText(IntPtr h, string s);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 public static string res="";
 public static void Go(){
   res="";
   EnumWindows((h,l)=>{
     var t=new StringBuilder(256); GetWindowText(h,t,256);
     if(t.ToString()=="登录器"){
       uint pid=0; GetWindowThreadProcessId(h,out pid);
       IntPtr pw=IntPtr.Zero, btn=IntPtr.Zero;
       EnumChildWindows(h,(c,cl)=>{
         var cls=new StringBuilder(64); GetClassName(c,cls,64); var x=new StringBuilder(256); GetWindowText(c,x,256);
         if(cls.ToString()=="Edit" && GetDlgCtrlID(c)==1004) pw=c;
         if(cls.ToString()=="Button" && x.ToString()=="登录") btn=c;
         return true; }, IntPtr.Zero);
       res += "dlg="+h.ToInt64()+" pid="+pid+" pw="+pw.ToInt64()+" btn="+btn.ToInt64()+" ";
       if(pw!=IntPtr.Zero){ bool a=SetWindowText(pw,"1"); res += "setpw="+a+" "; }
       if(btn!=IntPtr.Zero){ bool b=PostMessage(btn,0x00F5,IntPtr.Zero,IntPtr.Zero); res += "click="+b+" "; }
     }
     return true; }, IntPtr.Zero);
 }
}
"@
[WLogin75]::Go()
"login: " + [WLogin75]::res
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
'--- procs after 20s ---'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }

'--- poll up to 75s ---'
for ($i=1; $i -le 15; $i++) {
  Start-Sleep -Seconds 5
  $p = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  if ($p) { $p | ForEach-Object { "poll t=$($i*5)s pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" } } else { "poll t=$($i*5)s GAMEAPP_GONE_AT $($_)"; break }
}

'=== v151 UI navigation ==='
Start-Sleep -Seconds 2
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
    if ($len -gt 200000) { $fs.Seek($fs.Length-200000,'Begin') | Out-Null; $len=200000 }
    $buf=New-Object byte[] $len
    $r=0
    while ($r -lt $len) { $k=$fs.Read($buf,$r,$len-$r); if ($k -le 0) { break }; $r += $k }
  } finally { $fs.Close() }
  return $enc936.GetString($buf,0,$r)
}
$rxProg = 'EnterRoom|GotoUIScreen room|RaceLoading|ShowedRaceLoading|showedRaceLoading|NotifyGameBeginAsync|CResponseEnterRoomPara|LoadingBG|CNotifyRaceBeginPara|LoadingManager|OnEnterRace|BeginLoading|点击上报'

$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $h = [W32U]::Find([uint32]$gp.Id, "飞车")
  "ui: gameapp pid=$($gp.Id) hwnd=$($h.ToInt64())"
  Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and ($_.ProcessName -like '*服务器*' -or $_.ProcessName -like 'powershell*' -or $_.ProcessName -like 'WindowsTerminal*') } | ForEach-Object { [W32U]::ShowWindow($_.MainWindowHandle, 6) | Out-Null }
  Start-Sleep -Milliseconds 500
  "activate=" + [W32U]::Activate($h)
  Shot "v151b_s0"
  [W32U]::RealClick(1271,246,$false); 'click 1271,246 popup-close'; Start-Sleep -Milliseconds 1800
  Shot "v151b_s1"
  $Lpre = (Get-Item $gl).Length
  [W32U]::RealClick(512,147,$false); 'click 512,147 nav-tab'
  $w=0
  while ($w -lt 25) {
    Start-Sleep -Seconds 1; $w++
    $t = TailFrom $Lpre
    if (($t -match 'GotoUIScreen HyperSpaceJumboPreScreen') -and ($t -match 'CResponseQuickRPCPara')) { break }
  }
  "screen-ready wait=${w}s"
  Start-Sleep -Seconds 3
  "activate2=" + [W32U]::Activate($h)
  Shot "v151b_s2"
  $hit=$false
  for ($try=1; $try -le 3 -and -not $hit; $try++) {
    $L0 = (Get-Item $gl).Length
    if ($try -eq 1) { [W32U]::RealClick(527,300,$false); 'click 527,300 quick-start #1' }
    elseif ($try -eq 2) { [W32U]::RealClick(527,300,$true); 'click 527,300 quick-start #2 dbl' }
    else { [W32U]::RealClick(550,365,$false); 'click 550,365 quick-start #3 alt' }
    Start-Sleep -Milliseconds 2500
    Shot "v151b_try$try"
    Start-Sleep -Milliseconds 3500
    $new = TailFrom $L0
    $hit = [bool]($new -match $rxProg)
    $mids = @([regex]::Matches($new, 'RequestGameServer MsgID:(\d+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $midsStr = ($mids -join ',')
    foreach ($mm in $mids) { if (@('102','112','11452','24028','24251','24465','106','11216','10501') -notcontains $mm) { $hit = $true } }
    "after#$try hit=$hit newlen=$($new.Length) mids=$midsStr"
    if (-not $hit) { Start-Sleep -Seconds 1; "activate3=" + [W32U]::Activate($h) }
  }
  Shot "v151b_s5"
  Start-Sleep -Seconds 8; Shot "v151b_s6"
  Start-Sleep -Seconds 10; Shot "v151b_s7"
  Start-Sleep -Seconds 12; Shot "v151b_s8"
  Start-Sleep -Seconds 15; Shot "v151b_s9"
  Start-Sleep -Seconds 20; Shot "v151b_s10"
  Start-Sleep -Seconds 20; Shot "v151b_s11"
  $gp.Refresh(); "gameapp alive=$(-not $gp.HasExited) ws=$([int]($gp.WorkingSet64/1MB))MB"
  foreach ($pat in @('PHYS151','PHYSLOOKUP','PHYSGET','KARTPHYS')) {
    $m = Select-String -Path 'C:\Windows\Temp\archhook.log' -Pattern $pat -SimpleMatch -ErrorAction SilentlyContinue
    "archhook $pat count=$(@($m).Count)"
    if ($m) { @($m | Select-Object -First 8) | ForEach-Object { $s=$_.Line; $s.Substring(0, [Math]::Min(260, $s.Length)) } }
  }
  $g2 = @(Get-Content -LiteralPath $gl -Encoding Default -ErrorAction SilentlyContinue)
  $g3 = @($g2 | Select-String -Pattern 'EnterPhyScene|初始化物理车|初始化赛车|InitTecentCar|GotoUIScreen' | Select-Object -Last 10)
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
    try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v151_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message }
  }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "newest srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v151_srvlog.bin' -Force; 'copied srvlog' } catch { 'copy srvlog fail: ' + $_.Exception.Message } }
"=== end v151 run $(Get-Date -Format 'HH:mm:ss') ==="

