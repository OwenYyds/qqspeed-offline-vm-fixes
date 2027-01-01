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

'--- patch ASpeedConfig.yml mode28346 1 -> 2 ---'
$ac = Join-Path $sd 'Config\ASpeedConfig.yml'
$bakac = $ac + '.bak-mode28346'
if (-not (Test-Path $bakac)) { Copy-Item -LiteralPath $ac -Destination $bakac -Force; 'backup ASpeedConfig.yml -> bak-mode28346' }
$abytes=[IO.File]::ReadAllBytes($ac)
$atext=$enc.GetString($abytes)
$anl = if ($atext.Contains("`r`n")) { "`r`n" } else { "`n" }
$alines = $atext -split "`r?`n"
for ($i=0; $i -lt $alines.Count; $i++) { if ($alines[$i] -match '^\s*mode28346\s*:') { $alines[$i] = '  mode28346: 2 ##v147 test: 2=Kart28346'; "mode28346 line $i -> " + $alines[$i] } }
[IO.File]::WriteAllBytes($ac, $enc.GetBytes(($alines -join $anl)))

'--- start server ---'
$sp = Start-Process -FilePath (Join-Path $sd '点我启动服务器 别乱点.exe') -WorkingDirectory $sd -PassThru
"server start pid=$($sp.Id) at $(Get-Date -Format 'HH:mm:ss')"
$listen=$false
for ($i=0; $i -lt 18; $i++) { Start-Sleep -Seconds 5; $ns = netstat -ano | Select-String ':27015.*LISTENING'; if ($ns) { $listen=$true; "27015 listening after $(($i+1)*5)s: " + ($ns | Select-Object -First 1).ToString(); break } }
if (-not $listen) { 'WARN 27015 not listening after 90s' }
'=== v147 (SyncTime=30000) deploy + launch ==='
foreach ($f in 'archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin') { $p="C:\Windows\Temp\$f"; try { Remove-Item -LiteralPath $p -Force -ErrorAction Stop; "removed $f" } catch { "rm $f : " + $_.Exception.Message } }
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v146.dll',$dst,$true); 'copied v147dll' } catch { 'copy fail: ' + $_.Exception.Message }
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
'--- recent app crash events ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 3 -ErrorAction SilentlyContinue | ForEach-Object { $m = ($_.Message -replace "`r?`n",' '); $m.Substring(0, [Math]::Min(220, $m.Length)) }
'--- log sizes ---'
Get-Item C:\Windows\Temp\archhook.log,C:\Windows\Temp\game_plain.log,C:\Windows\Temp\render.log,C:\Windows\Temp\dbg.log -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin','c2s_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) {
    try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v147_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message }
  }
}
$lg = Get-ChildItem 'C:\Games\QQSpeed\服务器\bin\Logs\*_log.txt' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) { "newest srvlog=$($lg.Name) len=$($lg.Length) mtime=$($lg.LastWriteTime.ToString('HH:mm:ss'))"; try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v147_srvlog.bin' -Force; 'copied srvlog' } catch { 'copy srvlog fail: ' + $_.Exception.Message } }
"=== end v147 run $(Get-Date -Format 'HH:mm:ss') ==="

