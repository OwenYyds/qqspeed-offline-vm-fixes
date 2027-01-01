$ErrorActionPreference='Continue'
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WinEnum {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static string Text(IntPtr h){ var sb=new StringBuilder(512); GetWindowText(h,sb,512); return sb.ToString(); }
  public static string Cls(IntPtr h){ var sb=new StringBuilder(256); GetClassName(h,sb,256); return sb.ToString(); }
  public static List<IntPtr> Tops = new List<IntPtr>();
  public static List<IntPtr> Kids = new List<IntPtr>();
  public static int ClickFatal() {
    int clicked=0; Tops.Clear(); Kids.Clear();
    EnumWindows((h,l)=>{ Tops.Add(h); return true; }, IntPtr.Zero);
    foreach (var h in Tops) {
      string t=Text(h); if (t != "Fatal Error") continue;
      uint pid; GetWindowThreadProcessId(h, out pid);
      Console.WriteLine("Fatal Error hwnd="+h+" pid="+pid+" class="+Cls(h));
      Kids.Clear(); EnumChildWindows(h,(k,l)=>{ Kids.Add(k); return true; }, IntPtr.Zero);
      foreach (var k in Kids) {
        string kt=Text(k), kc=Cls(k);
        Console.WriteLine("   child hwnd="+k+" class="+kc+" text=["+kt+"]");
        if (kc=="Button" && kt=="OK") { PostMessage(k, 0x00F5, IntPtr.Zero, IntPtr.Zero); clicked++; Console.WriteLine("   -> BM_CLICK OK posted"); }
      }
    }
    return clicked;
  }
}
"@
$total=0
for ($i=0; $i -lt 12; $i++) {
  $c=[WinEnum]::ClickFatal()
  $total += $c
  if ($c -eq 0 -and $i -gt 0) { break }
  Start-Sleep -Seconds 1
}
"total clicked=$total"
Start-Sleep -Seconds 5
"--- dumps ---"
Get-ChildItem -Path 'C:\Games\QQSpeed\dumps' -Filter '*.dmp' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String
"--- processes ---"
Get-CimInstance Win32_Process | Where-Object { $_.Name -match 'GameApp|点这个 别乱点|点我启动服务器' } | ForEach-Object { "{0} parent={1} name={2} wsMB={3}" -f $_.ProcessId,$_.ParentProcessId,$_.Name,[int]($_.WorkingSetSize/1MB) }
"--- newest app events ---"
Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1000; StartTime=(Get-Date).AddMinutes(-3)} -ErrorAction SilentlyContinue | Select-Object -First 1 TimeCreated,Message | Format-List
