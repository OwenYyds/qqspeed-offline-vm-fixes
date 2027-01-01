$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class DlgMon3 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  public static string Text(IntPtr h){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static string[] List() {
    var res=new List<string>(); var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      string t=Text(h), c=Cls(h);
      if (c!="#32770") continue;
      string tl=t.ToLowerInvariant();
      if (!(tl=="version.dll" || tl=="fatal error" || tl.Contains("application error") || tl.StartsWith("warning (") || tl.Contains("ace center"))) continue;
      IntPtr ok=IntPtr.Zero;
      EnumChildWindows(h,(k,l)=>{ if (Cls(k)=="Button" && (Text(k)=="OK" || Text(k)=="确定")) { ok=k; return false; } return true; }, IntPtr.Zero);
      res.Add(h.ToInt64()+"|"+t+"|"+ok.ToInt64());
    }
    return res.ToArray();
  }
  public static string[] Tops() {
    var res=new List<string>(); var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      string t=Text(h), c=Cls(h); if (t.Length==0 && c!="#32770") continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      res.Add(h.ToInt64()+" pid="+pid+" class="+c+" title=["+t+"]");
    }
    return res.ToArray();
  }
  public static bool Dismiss(long hwndLong, long okLong) {
    IntPtr h=new IntPtr(hwndLong), ok=new IntPtr(okLong);
    if (ok!=IntPtr.Zero) PostMessage(ok, 0x00F5, IntPtr.Zero, IntPtr.Zero);
    uint fgpid=0; uint fgtid=GetWindowThreadProcessId(h, out fgpid); uint cur=GetCurrentThreadId();
    AttachThreadInput(cur, fgtid, true);
    ShowWindow(h, 9); BringWindowToTop(h); SetForegroundWindow(h); SetFocus(ok);
    keybd_event(0x0D,0x1C,0,UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(0x0D,0x1C,2,UIntPtr.Zero);
    AttachThreadInput(cur, fgtid, false);
    System.Threading.Thread.Sleep(300);
    return !IsWindowVisible(h);
  }
}
"@
$d='C:\Games\QQSpeed\QQ飞车单机版'
$launcher=Join-Path $d '点这个 别乱点.exe'
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "pre-stop {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
$lp = Start-Process -FilePath $launcher -WorkingDirectory $d -PassThru
$t0=Get-Date
"launcher pid=$($lp.Id) at $($t0.ToString('HH:mm:ss.000'))"
$curPid=0; $prevSig=''; $prevNames=@(); $dismissed=@{}
for ($i=0; $i -lt 120; $i++) {
  Start-Sleep -Milliseconds 500
  $off=[math]::Round(((Get-Date)-$t0).TotalSeconds,1)
  $gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($gp) {
    if ($gp.Id -ne $curPid) { $curPid=$gp.Id; $prevSig=''; $prevNames=@(); "[+$off" + "s] GameApp START pid=$curPid" }
    try {
      $mods=@($gp.Modules)
      $names=@($mods | ForEach-Object { $_.ModuleName } | Sort-Object)
      $sig="$($names.Count)|"+($names -join ',')
      if ($sig -ne $prevSig) {
        $added=@($names | Where-Object { $prevNames -notcontains $_ })
        $removed=@($prevNames | Where-Object { $names -notcontains $_ })
        $extra=''
        foreach ($mn in @('libtcmalloc_minimal.dll','GameAppBase.dll','version.dll','Top-Kart.dll','Network.dll','AuroraRoomEditor.dll','ACE-Base64.dll','d3d9.dll','d3d11.dll','PhysXLoader64.dll','fmodex64.dll')) {
          $m=$mods | Where-Object { $_.ModuleName -eq $mn } | Select-Object -First 1
          if ($m) { $extra += " $mn=>$($m.FileName)" }
        }
        "[+$off" + "s] pid=$curPid wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($names.Count) added=[$($added -join ',')] removed=[$($removed -join ',')]$extra"
        $prevSig=$sig; $prevNames=$names
      }
    } catch { "[+$off" + "s] mods ERR: $_" }
  } elseif ($curPid -ne 0) {
    "[+$off" + "s] GameApp pid=$curPid EXITED"
    $curPid=0; $prevSig=''; $prevNames=@()
  }
  foreach ($ds in [DlgMon3]::List()) {
    $parts=$ds.Split('|'); $hw=$parts[0]; $tt=$parts[1]; $ok=$parts[2]
    if (-not $dismissed.ContainsKey($hw)) {
      $dismissed[$hw]=$true
      $gone=[DlgMon3]::Dismiss([long]$hw,[long]$ok)
      "[+$off" + "s] DIALOG hwnd=$hw title=[$tt] ok=$ok gone=$gone"
    }
  }
}
"--- final ---"
$gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $mods=@($gp.Modules)
  "GameApp ALIVE pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($mods.Count) mainTitle=[$($gp.MainWindowTitle)]"
  foreach ($t in $gp.Threads) { "  tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,3))" }
  $mods | Where-Object { $_.ModuleName -match 'Top-Kart|Network|Aurora|version|tcstub|libtcmalloc|GameApp|d3d|dxgi|PhysX|fmodex|GCloud|TenKart|TerSafe|ACE|combase|ole32|QQSpeed' } | ForEach-Object { "  MOD {0}  {1}" -f $_.ModuleName,$_.FileName }
} else { "GameApp NOT RUNNING" }
"--- processes ---"
Get-Process -Name GameApp,'点这个 别乱点',QQSpeedMonitor,QQSpeedCefProcess,QQSpeedChatBrowser,mysqld -ErrorAction SilentlyContinue | ForEach-Object { "  {0} pid={1} title=[{2}]" -f $_.ProcessName,$_.Id,$_.MainWindowTitle }
"--- visible top windows ---"
[DlgMon3]::Tops() | Select-Object -First 40
"--- System id26 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
"--- Application 1000/1001 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { $m=($_.Message -replace '\s+',' '); "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,$m.Substring(0,[Math]::Min(360,$m.Length)) }
