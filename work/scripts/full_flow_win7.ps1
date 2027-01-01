$ErrorActionPreference = "Continue"
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WFlow {
  public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc f, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  public static string T(IntPtr h){var s=new StringBuilder(512);GetWindowText(h,s,512);return s.ToString();}
  public static string C(IntPtr h){var s=new StringBuilder(128);GetClassName(h,s,128);return s.ToString();}
  public static string Dump() {
    var res = new StringBuilder();
    EnumWindows((h,l)=>{
      string c=C(h), t=T(h);
      if(IsWindowVisible(h)) {
        RECT r; GetWindowRect(h,out r);
        res.AppendLine("WIN h="+h.ToInt64()+" class=["+c+"] title=["+t+"] rect="+r.L+","+r.T+","+r.R+","+r.B);
      }
      return true; }, IntPtr.Zero);
    return res.ToString();
  }
  public static string ClickLogin(){
    string res="login-window-not-found";
    EnumWindows((h,l)=>{ if(!IsWindowVisible(h)) return true; if(T(h)=="登录器"){ res="login hwnd="+h+" buttons:"; EnumChildWindows(h,(c,l2)=>{ if(C(c)=="Button" && T(c)=="登录"){ bool ok=PostMessage(c,0x00F5,IntPtr.Zero,IntPtr.Zero); res+=" button="+c+" ok="+ok; } return true; },IntPtr.Zero); } return true; }, IntPtr.Zero);
    return res;
  }
  public static void HideSplashAndShowGame(uint gamePid, uint loaderPid){
    EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); string c=C(h);
      if(p==loaderPid && c=="QQSpeed"){ ShowWindow(h,0); }
      if(p==gamePid && c=="GAMEAPP"){ ShowWindow(h,5); }
      return true; }, IntPtr.Zero);
  }
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
}
"@
"=== CLOSE STALE ==="
Get-Process -Name GameApp,QQSpeedMonitor,QQDownloadAssistant -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process | Where-Object { $_.ExecutablePath -like '*点这个 别乱点.exe' } | ForEach-Object { "kill launcher pid=" + $_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2
$rd = 'C:\Games\QQSpeed\QQ飞车单机版\Releasephysx27_64'
$gameDir = 'C:\Games\QQSpeed\QQ飞车单机版'
$layers = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
New-Item -Path $layers -Force | Out-Null
$compatExes = @((Join-Path $gameDir '点这个 别乱点.exe'), (Join-Path $rd 'GameApp.exe'))
foreach ($exe in $compatExes) {
  New-ItemProperty -Path $layers -Name $exe -Value '~ WIN7RTM' -PropertyType String -Force | Out-Null
  "compat layer set: $exe = $((Get-ItemProperty -Path $layers -Name $exe).$exe)"
}
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\archhook_new.dll' -Destination (Join-Path $rd 'libtcmalloc_minimal.dll') -Force
"installed archhook sha=" + (Get-FileHash (Join-Path $rd 'libtcmalloc_minimal.dll') -Algorithm SHA256).Hash
Set-Content -LiteralPath 'C:\Windows\Temp\fix_device.txt' -Value '4' -Encoding ASCII
foreach ($f in 'archhook.log','render.log','dbg.log','snap.log','d3dcap.log','game_plain.log','game.log') {
  $p = Join-Path 'C:\Windows\Temp' $f
  if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
}
"server listen: " + ((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 27015,27016 } | ForEach-Object { "$($_.LocalPort)=$($_.OwningProcess)" }) -join ' ')
$p = Start-Process -FilePath (Join-Path $gameDir '点这个 别乱点.exe') -WorkingDirectory $gameDir -PassThru
"started launcher pid=$($p.Id) at " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 22
"=== WINDOWS BEFORE CLICK ==="
[WFlow]::Dump()
"=== CLICK ==="
[WFlow]::ClickLogin()
"click time " + (Get-Date -Format 'HH:mm:ss')
Start-Sleep -Seconds 115
"=== PROCS ==="
Get-Process -Name GameApp,QQSpeedMonitor,QQSpeedCefProcess,QQSpeedChatBrowser,QQDownloadAssistant -ErrorAction SilentlyContinue | ForEach-Object { "proc=$($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) responding=$($_.Responding) title=[$($_.MainWindowTitle)]" }
"=== WINDOWS AFTER ==="
[WFlow]::Dump()
"=== LOG SIZES ==="
Get-ChildItem C:\Windows\Temp\archhook.log,C:\Windows\Temp\render.log,C:\Windows\Temp\dbg.log,C:\Windows\Temp\snap.log,C:\Windows\Temp\game_plain.log -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + " " + $_.Length + " " + $_.LastWriteTime }
"=== COPY LOGS ==="
foreach ($f in 'render.log','archhook.log','dbg.log','snap.log','game_plain.log') {
  $src = Join-Path 'C:\Windows\Temp' $f
  if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination ('\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\flow_' + $f) -Force; "copied $f" }
}
