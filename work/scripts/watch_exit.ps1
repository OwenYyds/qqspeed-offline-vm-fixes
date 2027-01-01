$Watch = 30
$cfgLines = @('spoof_wow64_2=1','spoof_features=1','spoof_reg=1','spoof_machineattrs=1','spoof_firmware=0','log_path=C:\Windows\Temp\archhook.log')
$Cfg = $cfgLines -join "`r`n"
$ErrorActionPreference = 'Continue'
$log = 'C:\Windows\Temp\archhook.log'
$game = 'C:\Games\QQSpeed\QQ飞车单机版'
$rel = Join-Path $game 'Releasephysx27_64'
$host_share = '\\Mac\Home\Downloads\PJs\TXtrash\work\tests'

Add-Type -TypeDefinition @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class WinProbe {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, EnumProc p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public static string Text(IntPtr h){ var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<string> Dialogs() {
    var res=new List<string>();
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h);
      if(c=="#32770" && (t.IndexOf("version.dll",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Fatal Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Application Error",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("Warning",StringComparison.OrdinalIgnoreCase)>=0 || t.IndexOf("ACE Center",StringComparison.OrdinalIgnoreCase)>=0)) {
        uint pid; GetWindowThreadProcessId(h, out pid); RECT r; GetWindowRect(h, out r);
        var texts=new List<string>(); EnumChildWindows(h,(ch,l2)=>{ string ct=Text(ch); if(ct.Length>0 && texts.Count<8) texts.Add(ct.Replace("\r"," ").Replace("\n"," ")); return true; },IntPtr.Zero);
        res.Add(string.Format("{0}|{1}|{2}|{3}|{4}", h.ToInt64(), pid, t, c, string.Join(" / ", texts)));
      }
      return true;
    }, IntPtr.Zero);
    return res;
  }
  public static int Dismiss(string titlePart) {
    int n=0;
    EnumWindows((h,l)=>{
      if(!IsWindowVisible(h)) return true;
      string t=Text(h), c=Cls(h);
      if(c!="#32770") return true;
      bool match = (titlePart=="*") || (t.IndexOf(titlePart,StringComparison.OrdinalIgnoreCase)>=0);
      if(!match) return true;
      EnumChildWindows(h,(ch,l2)=>{ if(Cls(ch)=="Button"){ string ct=Text(ch); if(ct=="OK"||ct=="确定"){ PostMessage(ch,0x00F5,IntPtr.Zero,IntPtr.Zero); n++; } } return true; },IntPtr.Zero);
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
"@

function Stop-All {
  Get-Process -Name GameApp,ACE-Helper,'点这个 别乱点' -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); "stopped $($_.ProcessName) pid=$($_.Id)" } catch {} }
  Start-Sleep -Milliseconds 500
}
Stop-All
"--- version.dll proxy setup in Program Files\AntiCheatExpert ---"
Get-Process -Name ACE-Service64 -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill(); "stopped ACE-Service64 pid=$($_.Id)" } catch {} }
& sc.exe stop 'AntiCheatExpert Protection' 2>&1 | Out-String | ForEach-Object { $_.Trim() }
Start-Sleep -Milliseconds 500
$svc = 'C:\Program Files\AntiCheatExpert\ACE-Service64.exe'
$bak = 'C:\Games\QQSpeed\backup\ACE-Service64.exe.real'
$sfi = Get-Item $svc -ErrorAction SilentlyContinue
if (-not $sfi -or $sfi.Length -ne 3251160) { Copy-Item $bak $svc -Force; "restored real ACE-Service64.exe from backup" }
$sfi = Get-Item $svc; "ACE-Service64.exe size=$($sfi.Length) sha=$((Get-FileHash $svc -Algorithm SHA256).Hash)"
$proxyDst = 'C:\Program Files\AntiCheatExpert\version.dll'
Copy-Item (Join-Path $host_share 'acever_proxy.dll') $proxyDst -Force
$pfi = Get-Item $proxyDst; "proxy installed size=$($pfi.Length) sha=$((Get-FileHash $proxyDst -Algorithm SHA256).Hash)"
if (Test-Path 'C:\Windows\Temp\aceproxy.log') { Remove-Item 'C:\Windows\Temp\aceproxy.log' -Force }
Copy-Item (Join-Path $host_share 'libtcmalloc_minimal_full.dll') (Join-Path $rel 'libtcmalloc_minimal.dll') -Force
$fi = Get-Item (Join-Path $rel 'libtcmalloc_minimal.dll'); "hook dll installed(gamedir) path=$($fi.FullName) size=$($fi.Length) sha=$((Get-FileHash $fi.FullName -Algorithm SHA256).Hash)"
[IO.File]::WriteAllText('C:\Windows\Temp\archhook.cfg', $Cfg, (New-Object Text.UTF8Encoding($false)))
if (Test-Path $log) { Remove-Item $log -Force }
"cfg:`n$Cfg"
$launcher = Join-Path $game '点这个 别乱点.exe'
$p = Start-Process -FilePath $launcher -WorkingDirectory $game -PassThru
"launcher pid=$($p.Id) at $(Get-Date -Format 'HH:mm:ss.fff')"

Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class PWatch {
  [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint a, bool inh, int pid);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool GetExitCodeProcess(IntPtr h, out uint code);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
}
"@

$seen = @{}
$modSeen = @{}
$dismissed = 0
$procs = @{}
Get-CimInstance Win32_Process | ForEach-Object { $procs[[int]$_.ProcessId] = $_.Name }
$gaH = [IntPtr]::Zero
$gaPid = 0
$exitDone = $false
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($i=0; $i -lt 140; $i++) {
  Start-Sleep -Milliseconds 150
  $t = [math]::Round($sw.Elapsed.TotalSeconds,2)
  $cur = @{}
  Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | ForEach-Object {
    $id=[int]$_.ProcessId; $cur[$id]=$_.Name
    if (-not $procs.ContainsKey($id) -and $_.Name -notmatch '^(cmd|powershell|conhost|taskhostw|WmiPrvSE|wbemcons|svchost|RuntimeBroker)') {
      "NEWPROC +$t pid=$id ppid=$($_.ParentProcessId) name=$($_.Name) cmd=[$($_.CommandLine)]"
    }
  }
  $procs = $cur
  $dl = [WinProbe]::Dialogs()
  foreach ($d in $dl) { $parts=$d.Split('|'); if (-not $seen.ContainsKey($parts[0])) { $seen[$parts[0]]=1; "DIALOG +$t hwnd=$($parts[0]) title=[$($parts[2])] texts=[$($parts[4])]"; $n=[WinProbe]::Dismiss('*'); if($n -gt 0){$dismissed+=$n;"  dismissed buttons=$n"} } }
  if ($gaH -eq [IntPtr]::Zero) {
    $ga = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ga) {
      $gaPid = $ga.Id
      $gaH = [PWatch]::OpenProcess(0x00101000, $false, $gaPid)
      "GAMEAPP START pid=$gaPid at +$t handle=$gaH"
    }
  } elseif (-not $exitDone) {
    $w = [PWatch]::WaitForSingleObject($gaH, 0)
    if ($w -eq 0) {
      [uint32]$code = 0
      $ok = [PWatch]::GetExitCodeProcess($gaH, [ref]$code)
      "GAMEAPP EXIT pid=$gaPid code=0x$($code.ToString('X8')) ($code) at +$t ok=$ok"
      $exitDone = $true
      [void][PWatch]::CloseHandle($gaH); $gaH=[IntPtr]::Zero
    }
  }
  if ($i % 3 -eq 0) {
    $ga = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($ga) {
      $ml = @(Get-Process -Id $ga.Id -Module -ErrorAction SilentlyContinue | ForEach-Object { $_.ModuleName })
      $added = @($ml | Where-Object { -not $modSeen.ContainsKey($_) })
      $removed = @($modSeen.Keys | Where-Object { $ml -notcontains $_ })
      foreach ($m in $ml) { $modSeen[$m] = 1 }
      foreach ($m in $removed) { $modSeen.Remove($m) }
      if ($added.Count -gt 0 -or $removed.Count -gt 0 -or $i % 12 -eq 0) { "t=$t GameApp pid=$($ga.Id) wsMB=$([int]($ga.WorkingSet64/1MB)) threads=$($ga.Threads.Count) nmods=$($ml.Count) added=[$($added -join ',')] removed=[$($removed -join ',')]" }
    }
  }
}
"dismissed_total=$dismissed"
"--- popups last 2 min ---"
try { Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 5 | ForEach-Object { "POPUP $($_.TimeCreated.ToString('HH:mm:ss')) $($_.Properties[0].Value) :: $($_.Properties[1].Value)" } } catch {}
"--- processes ---"
Get-Process -Name GameApp,ACE-Helper,ACE-Service64,mysqld,'点这个 别乱点',QQSpeedMonitor -ErrorAction SilentlyContinue | ForEach-Object { "proc $($_.ProcessName) pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) title=[$($_.MainWindowTitle)]" }
"--- aceproxy tail ---"
if (Test-Path 'C:\Windows\Temp\aceproxy.log') { Get-Content 'C:\Windows\Temp\aceproxy.log' | Select-Object -Last 25 | ForEach-Object { $_ } } else { "aceproxy.log missing" }
"--- archhook log lines & tail ---"
if (Test-Path $log) { $lines = Get-Content $log; "lines=$($lines.Count)"; $lines | Select-Object -Last 50 | ForEach-Object { $_ } } else { "archhook.log missing" }
