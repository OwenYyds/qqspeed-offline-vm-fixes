$ErrorActionPreference = 'Continue'
$log = '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\memtree.txt'
Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
function W($m) { Add-Content -LiteralPath $log -Value $m -Encoding UTF8 }
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
using System.Collections.Generic;
public class MT {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static byte[] Read(IntPtr h, long addr, int size) {
    byte[] b = new byte[size]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr(addr), b, size, out r)) return null;
    return b;
  }
  public static long U64(IntPtr h, long addr) {
    byte[] b = Read(h, addr, 8);
    if (b == null) return -1;
    return BitConverter.ToInt64(b, 0);
  }
  public static string Strs(byte[] b) {
    if (b == null) return "(null)";
    StringBuilder sb = new StringBuilder();
    int i = 0;
    while (i < b.Length) {
      if (b[i] >= 32 && b[i] < 127) {
        int j = i;
        while (j < b.Length && b[j] >= 32 && b[j] < 127) j++;
        if (j - i >= 3) { sb.Append('[').Append(Encoding.ASCII.GetString(b, i, j - i)).Append(']'); }
        i = j;
      } else i++;
    }
    return sb.ToString();
  }
}
"@
$p = Get-Process GameApp -ErrorAction Stop | Select-Object -First 1
$h = [MT]::OpenProcess(0x0410, $false, $p.Id)
$tk = $p.Modules | Where-Object { $_.ModuleName -eq "Top-Kart.dll" } | Select-Object -First 1
$tkb = $tk.BaseAddress.ToInt64()
$root = [MT]::U64($h, $tkb + 0x2171380)
W ("pid=" + $p.Id + " tkbase=0x" + $tkb.ToString("X") + " root=0x" + $root.ToString("X"))
function DumpNode([long]$sp, [int]$depth, [string]$tag) {
  $vt = [MT]::U64($h, $sp)
  $fl = [MT]::U64($h, $sp + 0x5f0)
  $buf = [MT]::Read($h, $sp, 0x260)
  $strs = [MT]::Strs($buf)
  $cb = [MT]::U64($h, $sp + 0x38)
  $ce = [MT]::U64($h, $sp + 0x40)
  $cc = [MT]::U64($h, $sp + 0x48)
  $n = 0
  if ($cb -gt 0 -and $ce -gt $cb -and ($ce - $cb) -lt 0x100000) { $n = [int](($ce - $cb) / 8) }
  W (("  " * $depth) + $tag + " ptr=0x" + $sp.ToString("X") + " vt=0x" + $vt.ToString("X") + " fl=0x" + $fl.ToString("X") + " nchild=" + $n + " vec=0x" + $cb.ToString("X") + "/0x" + $ce.ToString("X") + "/0x" + $cc.ToString("X"))
  W (("  " * $depth) + "   strs: " + $strs)
  return @($cb, $n)
}
$r = DumpNode $root 0 "ROOT"
$cur = [MT]::U64($h, $root + 0xa60)
W ("cur=0x" + $cur.ToString("X"))
# dump root children (top-level widgets)
$cb = [MT]::U64($h, $root + 0x38); $ce = [MT]::U64($h, $root + 0x40)
W ("ROOT children vec 0x" + $cb.ToString("X") + " .. 0x" + $ce.ToString("X") + " n=" + [int](($ce - $cb) / 8))
$max = [Math]::Min([int](($ce - $cb) / 8), 80)
for ($i = 0; $i -lt $max; $i++) {
  $c = [MT]::U64($h, $cb + 8 * $i)
  if ($c -le 0) { continue }
  $vt = [MT]::U64($h, $c)
  $fl = [MT]::U64($h, $c + 0x5f0)
  $buf = [MT]::Read($h, $c, 0x260)
  W ("ROOTCHILD[$i] ptr=0x" + $c.ToString("X") + " vt=0x" + $vt.ToString("X") + " fl=0x" + $fl.ToString("X") + " : " + [MT]::Strs($buf))
}
# dump cur screen's children names only (first 40)
$cb = [MT]::U64($h, $cur + 0x38); $ce = [MT]::U64($h, $cur + 0x40)
$n = [int](($ce - $cb) / 8)
W ("CUR children n=" + $n)
$max = [Math]::Min($n, 60)
for ($i = 0; $i -lt $max; $i++) {
  $c = [MT]::U64($h, $cb + 8 * $i)
  if ($c -le 0) { continue }
  $vt = [MT]::U64($h, $c)
  $fl = [MT]::U64($h, $c + 0x5f0)
  $buf = [MT]::Read($h, $c, 0x260)
  W ("CURCHILD[$i] ptr=0x" + $c.ToString("X") + " vt=0x" + $vt.ToString("X") + " fl=0x" + $fl.ToString("X") + " : " + [MT]::Strs($buf))
}
[MT]::CloseHandle($h) | Out-Null
