$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class WFind {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L,T,R,B; }
  public static string T(IntPtr h){ var sb=new StringBuilder(1024); GetWindowText(h,sb,1024); return sb.ToString(); }
  public static string C(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static string[] FindAce() {
    var res=new List<string>(); var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      string t=T(h), c=C(h); if (!t.Contains("ACE Center")) continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      RECT r; GetWindowRect(h, out r);
      res.Add("TOP hwnd="+h.ToInt64()+" pid="+pid+" class="+c+" title=["+t+"] rect="+r.L+","+r.T+","+r.R+","+r.B);
      EnumChildWindows(h,(k,l)=>{ RECT cr; GetWindowRect(k,out cr); res.Add("  CHILD hwnd="+k.ToInt64()+" class="+C(k)+" text=["+T(k)+"] rect="+cr.L+","+cr.T+","+cr.R+","+cr.B); return true; }, IntPtr.Zero);
    }
    return res.ToArray();
  }
  public static string[] ListAllTitles() {
    var res=new List<string>(); var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      string t=T(h), c=C(h); if (t.Length==0 && c!="#32770") continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      res.Add(h.ToInt64()+" pid="+pid+" class="+c+" title=["+t+"]");
    }
    return res.ToArray();
  }
}
"@
$d='C:\Games\QQSpeed\QQ飞车单机版'
$rel=Join-Path $d 'Releasephysx27_64'
$bk='C:\Games\QQSpeed\backup'
$aceBk=Join-Path $bk 'ace_removed'
"now=$(Get-Date -Format 'HH:mm:ss.fff')"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点' } | ForEach-Object { "pre-stop {0} pid={1}" -f $_.Name,$_.ProcessId; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500
# restore ACE remnants
foreach ($sub in @('Releasephysx27_64','Releasephysx27')) {
  $src=Join-Path $aceBk $sub
  if (Test-Path -LiteralPath $src) {
    Get-ChildItem -LiteralPath $src -Recurse -Force -ErrorAction SilentlyContinue | ForEach-Object {
      $relp=$_.FullName.Substring($aceBk.Length).TrimStart('\')
      $dst=Join-Path $d $relp
      if ($_.PSIsContainer) { New-Item -ItemType Directory -Force -Path $dst | Out-Null }
      else { New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null; Copy-Item -LiteralPath $_.FullName -Destination $dst -Force }
    }
  }
}
"restored ACE: ACE-Base64 exists=$(Test-Path -LiteralPath (Join-Path $rel 'AntiCheatExpert\ACE-Base64.dll')) ACE-GameInfo exists=$(Test-Path -LiteralPath (Join-Path $rel 'AntiCheatExpert\ACE-GameInfo.dat'))"
# stock version.dll
Copy-Item -LiteralPath 'C:\Windows\System32\version.dll' -Destination (Join-Path $rel 'version.dll') -Force
"version.dll now size=$((Get-Item -LiteralPath (Join-Path $rel 'version.dll')).Length) sha=$((Get-FileHash -LiteralPath (Join-Path $rel 'version.dll') -Algorithm SHA256).Hash)"
$launcher=Join-Path $d '点这个 别乱点.exe'
$lp = Start-Process -FilePath $launcher -WorkingDirectory $d -PassThru
$t0=Get-Date
"launcher pid=$($lp.Id) at $($t0.ToString('HH:mm:ss.000'))"
$found=$false
for ($i=0; $i -lt 60; $i++) {
  Start-Sleep -Milliseconds 500
  $a=[WFind]::FindAce()
  if ($a.Count -gt 0) {
    $found=$true
    $off=[math]::Round(((Get-Date)-$t0).TotalSeconds,1)
    "[+$off" + "s] ACE DIALOG FOUND"
    $a | ForEach-Object { $_ }
    break
  }
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $gp) { $off=[math]::Round(((Get-Date)-$t0).TotalSeconds,1); "[+$off" + "s] GameApp not running"; break }
}
if ($found) {
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($gp) {
    "GameApp pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count)"
    $mods=@($gp.Modules)
    "modules n=$($mods.Count)"
    $mods | Where-Object { $_.ModuleName -match 'ACE|version|GameApp|Top-Kart|Network|libtcmalloc' } | ForEach-Object { "  MOD {0} {1}" -f $_.ModuleName,$_.FileName }
    $dump="C:\Games\QQSpeed\dumps\GameApp.exe.$($gp.Id).ace.dmp"
    New-Item -ItemType Directory -Force -Path 'C:\Games\QQSpeed\dumps' | Out-Null
    $out = & 'C:\Mac\Home\Downloads\PJs\TXtrash\work\tests\dumpproc.exe' $gp.Id $dump 2>&1
    "dumpproc: $out"
    if (Test-Path -LiteralPath $dump) { "dump size=$((Get-Item -LiteralPath $dump).Length)" }
  } else { "GameApp gone before dump" }
} else { "ACE dialog not found within window" }
"--- all visible titles ---"
[WFind]::ListAllTitles() | Select-Object -First 30
"--- System id26 last 1 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-1)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
"--- processes ---"
Get-Process -Name GameApp,'点这个 别乱点',ACE-Helper,ACE-Service64,mysqld -ErrorAction SilentlyContinue | ForEach-Object { "  {0} pid={1} title=[{2}]" -f $_.ProcessName,$_.Id,$_.MainWindowTitle }
