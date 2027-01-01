$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class DlgLoop {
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
  public static int DismissVersion() {
    int n=0; var tops=new List<IntPtr>();
    EnumWindows((h,l)=>{ tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in tops) {
      if (!IsWindowVisible(h)) continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      string t=Text(h), c=Cls(h);
      if (c!="#32770" || t!="version.dll") continue;
      IntPtr ok=IntPtr.Zero;
      EnumChildWindows(h,(k,l)=>{ if (Cls(k)=="Button" && Text(k)=="OK") { ok=k; return false; } return true; }, IntPtr.Zero);
      uint fgpid=0; uint fgtid=GetWindowThreadProcessId(h, out fgpid);
      uint cur=GetCurrentThreadId();
      AttachThreadInput(cur, fgtid, true);
      ShowWindow(h, 9); BringWindowToTop(h); SetForegroundWindow(h); SetFocus(ok);
      keybd_event(0x0D,0x1C,0,UIntPtr.Zero); System.Threading.Thread.Sleep(60); keybd_event(0x0D,0x1C,2,UIntPtr.Zero);
      AttachThreadInput(cur, fgtid, false);
      System.Threading.Thread.Sleep(250);
      bool gone = !IsWindowVisible(h);
      Console.WriteLine("  dismissed hwnd="+h+" pid="+pid+" ok="+ok+" gone="+gone);
      if (gone) n++;
    }
    return n;
  }
}
"@
$total=0
for ($i=0; $i -lt 30; $i++) {
  $c=[DlgLoop]::DismissVersion()
  if ($c -gt 0) {
    $total += $c
    $gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($gp) {
      $mods = @($gp.Modules)
      $sel = ($mods | Where-Object { $_.ModuleName -match 'Top-Kart|Network|Aurora|version|tcstub|libtcmalloc|GameApp|d3d|PhysX|fmodex|GCloud' } | ForEach-Object { $_.ModuleName }) -join ','
      "iter=$i at=$(Get-Date -Format 'HH:mm:ss.fff') wsMB=$([int]($gp.WorkingSet64/1MB)) threads=$($gp.Threads.Count) nmods=$($mods.Count) sel=[$sel]"
    } else { "iter=$i GameApp gone" }
    Start-Sleep -Milliseconds 300
  } else {
    Start-Sleep -Milliseconds 500
  }
}
"total_dismissed=$total"
Start-Sleep -Seconds 2
"--- final GameApp ---"
Get-Process -Name GameApp -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.Id) wsMB=$([int]($_.WorkingSet64/1MB)) threads=$($_.Threads.Count) nmods=$(@($_.Modules).Count)"; foreach($t in $_.Threads){ "  tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,3))" } }
"--- visible dialogs ---"
Get-Process | Where-Object { $_.MainWindowTitle -ne '' } | ForEach-Object { "{0} pid={1} title=[{2}]" -f $_.ProcessName,$_.Id,$_.MainWindowTitle }
"--- System popup events last 2 min ---"
Get-WinEvent -FilterHashtable @{LogName='System'; Id=26; StartTime=(Get-Date).AddMinutes(-2)} -ErrorAction SilentlyContinue | ForEach-Object { "{0} {1}" -f $_.TimeCreated,($_.Message -replace '\s+',' ') }
