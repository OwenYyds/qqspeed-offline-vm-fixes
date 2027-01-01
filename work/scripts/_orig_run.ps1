$ErrorActionPreference='Continue'
'=== restore original files + launch (no hooks) ==='
# 1) stop client + server processes
foreach ($n in 'GameApp','QQSpeedMonitor','QQSpeedChatBrowser') {
  Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
}
Get-Process | Where-Object { $_.ProcessName -like '点这个*' -or $_.ProcessName -like '点我启动服务器*' } | ForEach-Object { "kill $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3

$rd = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$sd = 'C:\Games\QQSpeed\服务器\bin'
$bk = 'C:\Games\QQSpeed\backup'

'--- backup current patched files ---'
try { Copy-Item -LiteralPath (Join-Path $rd 'libtcmalloc_minimal.dll') -Destination (Join-Path $bk 'libtcmalloc_minimal.dll.v83') -Force; 'backed up v83 dll -> backup\libtcmalloc_minimal.dll.v83' } catch { 'backup dll fail: ' + $_.Exception.Message }
try { Copy-Item -LiteralPath (Join-Path $sd '点我启动服务器 别乱点.exe') -Destination (Join-Path $bk 'server_437patch.exe') -Force; 'backed up patched server exe -> backup\server_437patch.exe' } catch { 'backup srv fail: ' + $_.Exception.Message }

'--- restore client dll ---'
try { Copy-Item -LiteralPath (Join-Path $bk 'libtcmalloc_minimal.dll.orig') -Destination (Join-Path $rd 'libtcmalloc_minimal.dll') -Force; 'restored client dll' } catch { 'restore dll fail: ' + $_.Exception.Message }
'dll sha=' + (Get-FileHash (Join-Path $rd 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash

'--- restore server exe ---'
try { Copy-Item -LiteralPath (Join-Path $sd '点我启动服务器 别乱点.exe.orig') -Destination (Join-Path $sd '点我启动服务器 别乱点.exe') -Force; 'restored server exe' } catch { 'restore srv fail: ' + $_.Exception.Message }
'srv sha=' + (Get-FileHash (Join-Path $sd '点我启动服务器 别乱点.exe') -Algorithm SHA256).Hash

'--- restore ASpeedConfig.yml from bak-tcplimit ---'
try { Copy-Item -LiteralPath (Join-Path $sd 'Config\ASpeedConfig.yml.bak-tcplimit') -Destination (Join-Path $sd 'Config\ASpeedConfig.yml') -Force; 'restored ASpeedConfig' } catch { 'restore cfg fail: ' + $_.Exception.Message }
'aspeed sha=' + (Get-FileHash (Join-Path $sd 'Config\ASpeedConfig.yml') -Algorithm SHA256).Hash

'--- start server ---'
$sp = Start-Process -FilePath (Join-Path $sd '点我启动服务器 别乱点.exe') -WorkingDirectory $sd -PassThru
"server start pid=$($sp.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 25
'netstat 27015:'
netstat -ano | Select-String ':27015' | ForEach-Object { $_.ToString() }
'newest server log:'
Get-ChildItem (Join-Path $sd 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { "{0} {1} {2}" -f $_.LastWriteTime.ToString('HH:mm:ss'), $_.Length, $_.Name }

'--- start client launcher ---'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$cp = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"client launcher pid=$($cp.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64())" }

Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WLoginOrig {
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
[WLoginOrig]::Go()
'login: ' + [WLoginOrig]::res
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 25
'--- procs after 25s ---'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }
'--- poll up to 60s ---'
for ($i=1; $i -le 12; $i++) {
  Start-Sleep -Seconds 5
  $p = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  if ($p) { $p | ForEach-Object { "poll t=$($i*5)s pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" } } else { "poll t=$($i*5)s GAMEAPP_GONE"; break }
}
'--- newest server log copy ---'
$lg = Get-ChildItem (Join-Path $sd 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($lg) {
  "newest log: $($lg.Name) $($lg.Length) $($lg.LastWriteTime.ToString('HH:mm:ss'))"
  try { Copy-Item -LiteralPath $lg.FullName -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\orig_srvlog.bin' -Force; 'copied orig_srvlog.bin' } catch { 'copy log fail: ' + $_.Exception.Message }
}
"=== end orig run $(Get-Date -Format 'HH:mm:ss') ==="
