$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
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
      string t=Text(h), c=Cls(h); string tl=t.ToLowerInvariant();
      if (c!="#32770") continue;
      if (!(tl=="version.dll" || tl=="fatal error" || tl.Contains("application error") || tl.StartsWith("warning ("))) continue;
      IntPtr ok=IntPtr.Zero;
      EnumChildWindows(h,(k,l)=>{ if (Cls(k)=="Button" && (Text(k)=="OK" || Text(k)=="确定")) { ok=k; return false; } return true; }, IntPtr.Zero);
      res.Add(h.ToInt64()+"|"+t+"|"+ok.ToInt64());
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
    AttachThreadInput(cur, fgtid, false); System.Threading.Thread.Sleep(300);
    return !IsWindowVisible(h);
  }
}
"@
$t0=Get-Date; $curPid=0; $prevSig=''; $prevNames=@(); $dismissed=@{}
for ($i=0; $i -lt 90; $i++) {
  $off=[math]::Round(((Get-Date)-$t0).TotalSeconds,1)
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($gp) {
    if ($gp.Id -ne $curPid) { $curPid=$gp.Id; $prevSig=''; $prevNames=@(); "[+$off" + "s] GameApp pid=$curPid wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count)" }
    try {
      $mods=@($gp.Modules); $names=@($mods | ForEach-Object { $_.ModuleName } | Sort-Object); $sig="$($names.Count)|"+($names -join ',')
      if ($sig -ne $prevSig) {
        $added=@($names | Where-Object { $prevNames -notcontains $_ }); $removed=@($prevNames | Where-Object { $names -notcontains $_ })
        $extra=''
        foreach ($mn in @('version.dll','VERSION.dll','Top-Kart.dll','Network.dll','AuroraRoomEditor.dll','ACE-Base64.dll','GameAppBase.dll')) { $m=$mods | Where-Object { $_.ModuleName -eq $mn } | Select-Object -First 1; if ($m) { $extra += " $mn=>$($m.FileName)" } }
        "[+$off" + "s] pid=$curPid wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($names.Count) added=[$($added -join ',')] removed=[$($removed -join ',')]$extra"
        $prevSig=$sig; $prevNames=$names
      }
    } catch { "[+$off" + "s] mods ERR: $_" }
  } elseif ($curPid -ne 0) { "[+$off" + "s] GameApp pid=$curPid EXITED"; $curPid=0; $prevSig=''; $prevNames=@() }
  foreach ($ds in [DlgMon3]::List()) {
    $parts=$ds.Split('|'); $hw=$parts[0]; $tt=$parts[1]; $ok=$parts[2]
    if (-not $dismissed.ContainsKey($hw)) { $dismissed[$hw]=$true; $gone=[DlgMon3]::Dismiss([long]$hw,[long]$ok); "[+$off" + "s] DIALOG hwnd=$hw title=[$tt] ok=$ok gone=$gone" }
  }
  Start-Sleep -Milliseconds 500
}
"--- final ---"
$gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) {
  $mods=@($gp.Modules)
  "GameApp ALIVE pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($mods.Count)"
  foreach ($t in $gp.Threads) { "  tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,3))" }
  $mods | ForEach-Object { "  MOD {0}  {1}" -f $_.ModuleName,$_.FileName }
} else { "GameApp NOT RUNNING" }
"--- dialogs remaining ---"; [DlgMon3]::List() | ForEach-Object { $_ }
"--- System id26 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
"--- Application 1000/1001 last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { $m=($_.Message -replace '\s+',' '); "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,$m.Substring(0,[Math]::Min(360,$m.Length)) }
