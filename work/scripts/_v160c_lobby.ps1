Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W32Wake { [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y); }
"@
[W32Wake]::SetCursorPos(900,300); Start-Sleep -Milliseconds 200
[W32Wake]::SetCursorPos(905,305); Start-Sleep -Milliseconds 200
[W32Wake]::SetCursorPos(900,300); Start-Sleep -Milliseconds 500
'woke display'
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
'=== v160 (SyncTime=30000) deploy + launch ==='
foreach ($f in 'archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin') { $p="C:\Windows\Temp\$f"; try { Remove-Item -LiteralPath $p -Force -ErrorAction Stop; "removed $f" } catch { "rm $f : " + $_.Exception.Message } }
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v160.dll',$dst,$true); 'copied v160dll' } catch { 'copy fail: ' + $_.Exception.Message }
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
for ($i=1; $i -le 5; $i++) {
  Start-Sleep -Seconds 5
  $p = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  if ($p) { $p | ForEach-Object { "poll t=$($i*5)s pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" } } else { "poll t=$($i*5)s GAMEAPP_GONE_AT $($_)"; break }
}

'=== v160 lobby wait ==='
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W32W {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
}
"@
$c=[W32W]::GetConsoleWindow(); if($c -ne [IntPtr]::Zero){ [W32W]::ShowWindow($c,0) | Out-Null }
$enc=[Text.Encoding]::GetEncoding(936)
$gl='C:\Windows\Temp\game_plain.log'
$inLobby=$false
for ($i=0; $i -lt 60; $i++) {
  Start-Sleep -Seconds 2
  if (Test-Path $gl) {
    try {
      $fs=[IO.File]::Open($gl,'Open','Read','ReadWrite'); $len=[int][Math]::Min(2000000,$fs.Length); $fs.Seek(-$len,'End')|Out-Null; $b=New-Object byte[] $len; [void]$fs.Read($b,0,$len); $fs.Close()
      $t=$enc.GetString($b)
      if ($t -match 'GotoUIScreen startmenu') { $inLobby=$true; "lobby reached at $(Get-Date -Format 'HH:mm:ss') (t=$($i*2)s)"; break }
    } catch { }
  }
}
"inLobby=$inLobby"
# wake display / cursor
[W32W]::SetCursorPos(900,300); Start-Sleep -Milliseconds 200
[W32W]::SetCursorPos(905,305); Start-Sleep -Milliseconds 200
[W32W]::SetCursorPos(900,300); Start-Sleep -Milliseconds 500
Start-Sleep -Seconds 2
$bmp=New-Object System.Drawing.Bitmap 3840,1920
$g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen(0,0,0,0,(New-Object System.Drawing.Size 3840,1920))
$g.Dispose()
$bmp.Save('C:\Windows\Temp\ui_v160c_lobby.png',[System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
try { Copy-Item -LiteralPath 'C:\Windows\Temp\ui_v160c_lobby.png' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v160c_lobby.png' -Force; 'copied shot' } catch { 'shot copy fail: ' + $_.Exception.Message }
Get-Process GameApp -ErrorAction SilentlyContinue | ForEach-Object { 'gameapp pid=' + $_.Id + ' ws=' + [int]($_.WorkingSet64/1MB) + ' resp=' + $_.Responding + ' title=[' + $_.MainWindowTitle + ']' }
Get-Process -Name GameApp -ErrorAction SilentlyContinue | Out-Null
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) { try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v160c_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message } }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "newest srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v160c_srvlog.bin' -Force; 'copied srvlog' } catch { 'copy srvlog fail: ' + $_.Exception.Message } }
"=== end v160c lobby $(Get-Date -Format 'HH:mm:ss') ==="
