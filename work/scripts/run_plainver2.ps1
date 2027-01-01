$ErrorActionPreference = 'Continue'
$vdir = 'C:\Games\QQSpeed\vtest'
$exe = Join-Path $vdir 'plainver.exe'
$dll = Join-Path $vdir 'version.dll'
$out = Join-Path $vdir 'plainver.out'; $err = Join-Path $vdir 'plainver.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class WAll {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  public static string List(int max) {
    var sb2 = new StringBuilder(); int n = 0;
    EnumWindows((h,l) => {
      if (n >= max) return false;
      if (!IsWindowVisible(h)) return true;
      uint wp; GetWindowThreadProcessId(h, out wp);
      var sb = new StringBuilder(256); GetWindowText(h, sb, 256);
      var cn = new StringBuilder(128); GetClassName(h, cn, 128);
      string t = sb.ToString();
      if (cn.ToString() == "#32770" || t.Length > 0) {
        sb2.AppendLine("WIN pid=" + wp + " cls=" + cn + " title=[" + t + "]");
        n++;
        EnumChildWindows(h, (c,l2) => {
          var tt = new StringBuilder(512); GetWindowText(c, tt, 512);
          var cc = new StringBuilder(128); GetClassName(c, cc, 128);
          if (tt.Length > 0) sb2.AppendLine("     child cls=" + cc + " text=[" + tt + "]");
          return true;
        }, IntPtr.Zero);
      }
      return true;
    }, IntPtr.Zero);
    return sb2.ToString();
  }
}
"@
$p = Start-Process -FilePath $exe -ArgumentList 'version.dll' -WorkingDirectory $vdir -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
"started pid=$($p.Id)"
Start-Sleep -Seconds 8
$p.Refresh(); "after 8s exited=$($p.HasExited) cpu=$([math]::Round($p.TotalProcessorTime.TotalSeconds,2)) threads=$($p.Threads.Count) wsMB=$([int]($p.WorkingSet64/1MB))"
"--- visible windows (global) ---"
[WAll]::List(40)
$p.Refresh(); if (-not $p.HasExited) { "--- modules of plainver ---"; try { ($p.Modules | ForEach-Object { $_.ModuleName + ' ' + [int]($_.ModuleMemorySize/1024) + 'KB' }) -join ', ' } catch { "ERR " + $_ } }
$p.Refresh(); if (-not $p.HasExited) { "--- threads ---"; foreach($t in $p.Threads){ "tid=$($t.Id) state=$($t.ThreadState) wait=$($t.WaitReason) cpu=$([math]::Round($t.TotalProcessorTime.TotalSeconds,2))" } }
if (-not $p.HasExited) { try { $p.Kill() } catch {}; "killed" }
"--- out ---"; if (Test-Path $out) { Get-Content $out -Raw }
"--- err ---"; if (Test-Path $err) { Get-Content $err -Raw }
