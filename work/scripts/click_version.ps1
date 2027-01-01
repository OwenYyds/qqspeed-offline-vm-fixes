$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WinEnum2 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string Text(IntPtr h){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<IntPtr> Tops = new List<IntPtr>();
  public static List<IntPtr> Kids = new List<IntPtr>();
  public static int ClickTarget() {
    int clicked=0; Tops.Clear();
    EnumWindows((h,l)=>{ Tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in Tops) {
      string t=Text(h); if (t != "version.dll" || !IsWindowVisible(h)) continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      Console.WriteLine("target hwnd="+h+" pid="+pid+" class="+Cls(h));
      Kids.Clear(); EnumChildWindows(h,(k,l)=>{ Kids.Add(k); return true; }, IntPtr.Zero);
      foreach (var k in Kids) {
        string kt=Text(k), kc=Cls(k);
        Console.WriteLine("   child hwnd="+k+" class="+kc+" text=["+kt+"]");
        if (kc=="Button" && (kt=="OK" || kt=="确定" || kt=="确定(O)")) { PostMessage(k, 0x00F5, IntPtr.Zero, IntPtr.Zero); clicked++; Console.WriteLine("   -> BM_CLICK posted"); }
      }
    }
    return clicked;
  }
}
"@
$c=[WinEnum2]::ClickTarget()
"clicked=$c"
Start-Sleep -Seconds 2
for ($i=1; $i -le 5; $i++) {
  $g=Get-Process -Name 'GameApp' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($g) {
    $mods=@(); try { $mods=$g.Modules | ForEach-Object { $_.ModuleName } } catch {}
    $sel=$mods | Where-Object { $_ -match 'GameApp|tcmalloc|tcstubx|version|Top-Kart|Network|Aurora|d3d|PhysX' }
    "after ${i}x2s: GameApp pid=$($g.Id) wsMB=$([int]($g.WorkingSet64/1MB)) threads=$($g.Threads.Count) nmods=$($mods.Count) sel=[$($sel -join ',')]"
  } else { "after ${i}x2s: GameApp NOT running" }
  Start-Sleep -Seconds 2
}
"--- processes ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点|点我启动服务器' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"--- newest System popup events ---"
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Application Popup'; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 3 TimeCreated,Id,Message | Format-List | Out-String
"--- newest Application errors ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000,1001; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 2 TimeCreated,Message | Format-List | Out-String
"--- windows ---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object Id,ProcessName,MainWindowTitle | Format-Table -AutoSize | Out-String
