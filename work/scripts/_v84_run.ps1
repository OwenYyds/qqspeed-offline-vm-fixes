$ErrorActionPreference='Continue'
'=== v84 deploy + launch ==='
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "kill stale GameApp pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Get-Process | Where-Object { $_.ProcessName -like '点这个*' -or $_.ProcessName -like '点我启动服务器*' -or $_.ProcessName -like 'QQSpeedMonitor*' -or $_.ProcessName -like 'QQSpeedChatBrowser*' } | ForEach-Object { "kill stale $($_.ProcessName) pid=$($_.Id)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 3

'--- restore 437-patched server exe + tcpLimit off ---'
$sd = 'C:\Games\QQSpeed\服务器\bin'
$bk = 'C:\Games\QQSpeed\backup'
try { Copy-Item -LiteralPath (Join-Path $bk 'server_437patch.exe') -Destination (Join-Path $sd '点我启动服务器 别乱点.exe') -Force; 'restored patched server exe' } catch { 'restore srv fail: ' + $_.Exception.Message }
'srv sha=' + (Get-FileHash -LiteralPath (Join-Path $sd '点我启动服务器 别乱点.exe') -Algorithm SHA256).Hash
$cfg = Join-Path $sd 'Config\ASpeedConfig.yml'
$enc = [Text.Encoding]::GetEncoding(936)
$text = $enc.GetString([IO.File]::ReadAllBytes($cfg))
$nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
$lines = $text -split "`r?`n"
$idx = -1
for ($i=0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^\s*tcpLimit:') { $idx=$i; break } }
$onIdx = -1
for ($i=$idx+1; $i -lt $lines.Count -and $i -lt $idx+8; $i++) { if ($lines[$i] -match '^\s*on:\s*(\d)') { $onIdx=$i; break } }
if ($onIdx -ge 0) {
  $lines[$onIdx] = [regex]::Replace($lines[$onIdx], '^(\s*on:\s*)1', '${1}0')
  [IO.File]::WriteAllBytes($cfg, $enc.GetBytes(($lines -join $nl)))
  "tcpLimit.on line -> " + $lines[$onIdx].Trim()
} else { 'tcpLimit.on not found idx=' + $idx }

'--- start server ---'
$sp = Start-Process -FilePath (Join-Path $sd '点我启动服务器 别乱点.exe') -WorkingDirectory $sd -PassThru
"server start pid=$($sp.Id) at $(Get-Date -Format 'HH:mm:ss')"
$listen = $false
for ($i=0; $i -lt 18; $i++) {
  Start-Sleep -Seconds 5
  $ns = netstat -ano | Select-String ':27015'
  if ($ns) { $listen = $true; "27015 listening after $(($i+1)*5)s: " + ($ns | Select-Object -First 1).ToString(); break }
}
if (-not $listen) { 'WARN 27015 not listening after 90s' }

'--- clean temp logs + install v84 dll ---'
foreach ($f in 'archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin') { $p="C:\Windows\Temp\$f"; try { Remove-Item -LiteralPath $p -Force -ErrorAction Stop; "removed $f" } catch { "rm $f : " + $_.Exception.Message } }
$rd='C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$dst=Join-Path $rd 'libtcmalloc_minimal.dll'
try { [IO.File]::Copy('\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new_v84.dll',$dst,$true); 'copied v84' } catch { 'copy fail: ' + $_.Exception.Message }
'installed sha=' + (Get-FileHash $dst -Algorithm SHA256).Hash

'--- start client launcher ---'
$gameDir='C:\Games\QQSpeed\QQ飞车单机版'
$p=Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64())" }
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class WLogin84 {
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
[WLogin84]::Go()
"login: " + [WLogin84]::res
"clicked at $(Get-Date -Format 'HH:mm:ss')"
Start-Sleep -Seconds 20
'--- procs after 20s ---'
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "proc=GameApp pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB mwh=$($_.MainWindowHandle.ToInt64()) title=[$($_.MainWindowTitle)]" }

'--- poll up to 75s ---'
for ($i=1; $i -le 15; $i++) {
  Start-Sleep -Seconds 5
  $p = Get-Process -Name GameApp -ErrorAction SilentlyContinue
  if ($p) { $p | ForEach-Object { "poll t=$($i*5)s pid=$($_.Id) ws=$([int]($_.WorkingSet64/1MB))MB" } } else { "poll t=$($i*5)s GAMEAPP_GONE"; break }
}
'--- recent app crash events ---'
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000} -MaxEvents 3 -ErrorAction SilentlyContinue | ForEach-Object { $m = ($_.Message -replace "`r?`n",' '); $m.Substring(0, [Math]::Min(220, $m.Length)) }
'--- log sizes ---'
Get-Item C:\Windows\Temp\archhook.log,C:\Windows\Temp\game_plain.log,C:\Windows\Temp\render.log,C:\Windows\Temp\dbg.log -ErrorAction SilentlyContinue | ForEach-Object { "$($_.Name) $($_.Length) $($_.LastWriteTime.ToString('HH:mm:ss'))" }
foreach ($f in @('archhook.log','game_plain.log','render.log','dbg.log','snap.log','s2c_dump.bin')) {
  $src = "C:\Windows\Temp\$f"
  if (Test-Path $src) {
    try { Copy-Item -LiteralPath $src -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v84_$f" -Force; "copied $f" } catch { "copy fail $f : " + $_.Exception.Message }
  }
}
'--- copy newest server log ---'
try {
  $srv = Get-ChildItem (Join-Path $sd 'Logs') -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($srv) {
    "srvlog=$($srv.Name) len=$($srv.Length) time=$($srv.LastWriteTime.ToString('HH:mm:ss'))"
    $fs = [IO.File]::Open($srv.FullName,'Open','Read','ReadWrite')
    $ms = New-Object IO.MemoryStream
    $fs.CopyTo($ms); $fs.Close()
    [IO.File]::WriteAllBytes('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v84_srvlog.bin', $ms.ToArray())
    "copied srvlog bytes=$($ms.Length)"
  }
} catch { 'srvlog copy fail: ' + $_.Exception.Message }
"=== end v84 run $(Get-Date -Format 'HH:mm:ss') ==="
