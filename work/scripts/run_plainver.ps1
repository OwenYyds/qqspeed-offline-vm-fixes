$ErrorActionPreference = 'Continue'
$vdir = 'C:\Games\QQSpeed\vtest'
$exe = Join-Path $vdir 'plainver.exe'
Copy-Item -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\tests\plainver.exe' -Destination $exe -Force
"plainver.exe sha=" + (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
$dll = Join-Path $vdir 'version.dll'
$fi = Get-Item -LiteralPath $dll
"version.dll size=$($fi.Length) sha=" + (Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
$out = Join-Path $vdir 'plainver.out'; $err = Join-Path $vdir 'plainver.err'
Remove-Item $out,$err -ErrorAction SilentlyContinue
Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public class WPlain {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr p, EnumProc cb, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder sb, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  public static string Describe(uint pid) {
    var sb2 = new StringBuilder();
    EnumWindows((h,l) => {
      uint wp; GetWindowThreadProcessId(h, out wp);
      if (wp == pid && IsWindowVisible(h)) {
        var sb = new StringBuilder(256); GetWindowText(h, sb, 256);
        var cn = new StringBuilder(128); GetClassName(h, cn, 128);
        sb2.AppendLine("TOP h=" + h + " cls=" + cn + " title=[" + sb + "]");
        EnumChildWindows(h, (c,l2) => {
          var t = new StringBuilder(512); GetWindowText(c, t, 512);
          var c2 = new StringBuilder(128); GetClassName(c, c2, 128);
          sb2.AppendLine("   child cls=" + c2 + " text=[" + t + "]");
          return true;
        }, IntPtr.Zero);
      }
      return true;
    }, IntPtr.Zero);
    return sb2.ToString();
  }
  public static int ClickOk(uint pid) {
    int n = 0;
    EnumWindows((h,l) => {
      uint wp; GetWindowThreadProcessId(h, out wp);
      if (wp == pid && IsWindowVisible(h)) {
        var cn = new StringBuilder(128); GetClassName(h, cn, 128);
        if (cn.ToString() == "#32770") {
          EnumChildWindows(h, (c,l2) => {
            var c2 = new StringBuilder(128); GetClassName(c, c2, 128);
            if (c2.ToString() == "Button") { PostMessage(c, 0x00F5 /*BM_CLICK*/, IntPtr.Zero, IntPtr.Zero); n++; }
            return true;
          }, IntPtr.Zero);
          PostMessage(h, 0x0111 /*WM_COMMAND*/, (IntPtr)1, IntPtr.Zero);
          PostMessage(h, 0x0010 /*WM_CLOSE*/, IntPtr.Zero, IntPtr.Zero);
        }
      }
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
"@
$p = Start-Process -FilePath $exe -ArgumentList 'version.dll' -WorkingDirectory $vdir -RedirectStandardOutput $out -RedirectStandardError $err -PassThru
"started pid=$($p.Id) at $(Get-Date -Format HH:mm:ss.fff)"
for ($i=1; $i -le 24; $i++) {
  Start-Sleep -Seconds 5
  $p.Refresh()
  if ($p.HasExited) { "t=$($i*5)s exited=True code=$($p.ExitCode)"; break }
  "t=$($i*5)s exited=False cpu=$([math]::Round($p.TotalProcessorTime.TotalSeconds,2)) wsMB=$([int]($p.WorkingSet64/1MB)) threads=$($p.Threads.Count)"
}
if (-not $p.HasExited) {
  "--- windows of pid ---"
  [WPlain]::Describe([uint32]$p.Id)
  "clicked=" + [WPlain]::ClickOk([uint32]$p.Id)
  Start-Sleep -Seconds 3
  $p.Refresh()
  "after click exited=$($p.HasExited)"
  if (-not $p.HasExited) { "still alive; describing again"; [WPlain]::Describe([uint32]$p.Id); try { $p.Kill() } catch {}; "killed" }
}
if ($p.HasExited) { "exitcode=$($p.ExitCode)" }
"--- out ---"; if (Test-Path $out) { Get-Content $out -Raw }
"--- err ---"; if (Test-Path $err) { Get-Content $err -Raw }
Copy-Item $out 'C:\Games\QQSpeed\vtest\plainver_out.txt' -ErrorAction SilentlyContinue
