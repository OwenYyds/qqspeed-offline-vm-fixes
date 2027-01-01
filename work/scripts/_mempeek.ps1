$ErrorActionPreference = 'Continue'
$log = '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\mempeek.txt'
Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
function W($m) { Add-Content -LiteralPath $log -Value $m -Encoding UTF8 }
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class MP {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static byte[] Read(IntPtr h, long addr, int size) {
    byte[] b = new byte[size]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr(addr), b, size, out r)) return null;
    return b;
  }
  public static string Ascii(byte[] b) {
    if (b == null) return "";
    StringBuilder sb = new StringBuilder();
    foreach (byte x in b) { if (x >= 32 && x < 127) sb.Append((char)x); else sb.Append('.'); }
    return sb.ToString();
  }
}
"@
$p = Get-Process GameApp -ErrorAction Stop | Select-Object -First 1
$h = [MP]::OpenProcess(0x0410, $false, $p.Id)
W ("pid=" + $p.Id + " handle=" + $h)
$tk = $p.Modules | Where-Object { $_.ModuleName -eq "Top-Kart.dll" } | Select-Object -First 1
$tkb = $tk.BaseAddress.ToInt64()
W ("tkbase=0x" + $tkb.ToString("X"))
function U64([IntPtr]$h, [long]$a) {
  $b = [MP]::Read($h, $a, 8)
  if ($b -eq $null) { return [long]-1 }
  return [BitConverter]::ToInt64($b, 0)
}
$root = U64 $h ($tkb + 0x2171380)
W ("root=0x" + $root.ToString("X"))
$cur = U64 $h ($root + 0xa60)
$sb = U64 $h ($root + 0xa68)
$se = U64 $h ($root + 0xa70)
$fbf8 = [BitConverter]::ToInt32([MP]::Read($h, $root + 0xbf8, 4), 0)
W ("cur=0x" + $cur.ToString("X") + " screens_begin=0x" + $sb.ToString("X") + " end=0x" + $se.ToString("X") + " n=" + (($se - $sb) / 8) + " bf8=" + $fbf8)
$n = [int](($se - $sb) / 8)
for ($i = 0; $i -lt $n -and $i -lt 64; $i++) {
  $a = $sb + 8 * $i
  $sp = U64 $h $a
  if ($sp -le 0) { W ("[$i] null"); continue }
  $vt = U64 $h $sp
  $fl = [BitConverter]::ToUInt32([MP]::Read($h, $sp + 0x5f0, 4), 0)
  $buf = [MP]::Read($h, $sp, 0x200)
  $asc = [MP]::Ascii($buf)
  $mark = ""
  if ($sp -eq $cur) { $mark = " <== CUR" }
  W ("[$i] ptr=0x" + $sp.ToString("X") + " vt=0x" + $vt.ToString("X") + " fl5f0=0x" + $fl.ToString("X8") + $mark)
  W ("    asc: " + $asc)
}
[MP]::CloseHandle($h) | Out-Null
