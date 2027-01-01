$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public class DlgLoop2 {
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
  public static int DismissAll() {
    int n=0; var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      string t=Text(h), c=Cls(h);
      if (c!="#32770") continue;
      if (!(t=="version.dll" || t=="Fatal Error" || t.Contains("Application Error") || t.StartsWith("Warning ("))) continue;
      IntPtr ok=IntPtr.Zero;
      EnumChildWindows(h,(k,l)=>{ if (Cls(k)=="Button" && (Text(k)=="OK" || Text(k)=="确定")) { ok=k; return false; } return true; }, IntPtr.Zero);
      Console.WriteLine("  dismiss hwnd="+h+" pid="+pid+" title=["+t+"] ok="+ok);
      if (ok!=IntPtr.Zero) PostMessage(ok, 0x00F5, IntPtr.Zero, IntPtr.Zero);
      uint fgpid=0; uint fgtid=GetWindowThreadProcessId(h, out fgpid); uint cur=GetCurrentThreadId();
      AttachThreadInput(cur, fgtid, true);
      ShowWindow(h, 9); BringWindowToTop(h); SetForegroundWindow(h); SetFocus(ok);
      keybd_event(0x0D,0x1C,0,UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(0x0D,0x1C,2,UIntPtr.Zero);
      AttachThreadInput(cur, fgtid, false); System.Threading.Thread.Sleep(250);
      if (!IsWindowVisible(h)) n++;
    }
    return n;
  }
}
"@
$gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if ($gp) { "before: pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$(@($gp.Modules).Count)" } else { "before: no GameApp" }
$c=[DlgLoop2]::DismissAll(); "dismissed=$c"
for ($i=0; $i -lt 16; $i++) {
  Start-Sleep -Milliseconds 500
  $gp=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $gp) { "after +$([math]::Round(($i+1)*0.5,1))s: GameApp EXITED"; break }
  $mods=@($gp.Modules)
  $sel=($mods | Where-Object { $_.ModuleName -match 'Top-Kart|Network|Aurora|version|tcstub|libtcmalloc|GameApp|d3d|PhysX|fmodex|GCloud|TenKart|TerSafe' } | ForEach-Object { $_.ModuleName }) -join ','
  "after +$([math]::Round(($i+1)*0.5,1))s: pid=$($gp.Id) wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($mods.Count) sel=[$sel]"
}
"--- dialogs remaining ---"
Get-Process | Where-Object { $_.MainWindowTitle -ne '' -and $_.ProcessName -eq 'csrss' } | ForEach-Object { "csrss title=[$($_.MainWindowTitle)]" }
"--- System id26 last 1 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-1)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
"--- Application 1000/1001 last 1 min ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-1)} -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { $m=($_.Message -replace '\s+',' '); "{0} id={1} {2}" -f $_.TimeCreated,$_.Id,$m.Substring(0,[Math]::Min(360,$m.Length)) }
