$ErrorActionPreference = 'Continue'
$log = '\\Mac\Home\Downloads\PJs\TXtrash\work\agent_dumps\mempeek2.txt'
Remove-Item -LiteralPath $log -ErrorAction SilentlyContinue
function W($m) { Add-Content -LiteralPath $log -Value $m -Encoding UTF8 }
Add-Type -TypeDefinition @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public class MQ {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);
  public static byte[] Read(IntPtr h, long addr, int size) {
    byte[] b = new byte[size]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr(addr), b, size, out r)) return null;
    return b;
  }
  public static string Hex(byte[] b) {
    if (b == null) return "(null)";
    StringBuilder sb = new StringBuilder();
    for (int i = 0; i < b.Length; i += 16) {
      StringBuilder a = new StringBuilder();
      for (int j = i; j < Math.Min(i + 16, b.Length); j++) {
        a.Append(b[j].ToString("x2")).Append(' ');
        if (b[j] >= 32 && b[j] < 127) sb.Append((char)b[j]); else sb.Append('.');
      }
      sb.Insert(sb.Length - Math.Min(16, b.Length - i), a.ToString().PadRight(48) + "  ");
      sb.Append('\n');
    }
    return sb.ToString();
  }
}
"@
$p = Get-Process GameApp -ErrorAction Stop | Select-Object -First 1
$h = [MQ]::OpenProcess(0x0410, $false, $p.Id)
$tk = $p.Modules | Where-Object { $_.ModuleName -eq "Top-Kart.dll" } | Select-Object -First 1
$tkb = $tk.BaseAddress.ToInt64()
$root = [BitConverter]::ToInt64([MQ]::Read($h, $tkb + 0x2171380, 8), 0)
$sb = [BitConverter]::ToInt64([MQ]::Read($h, $root + 0xa68, 8), 0)
$obj = [BitConverter]::ToInt64([MQ]::Read($h, $sb + 16, 8), 0)
W ("obj[2]=0x" + $obj.ToString("X"))
W ([MQ]::Hex([MQ]::Read($h, $obj, 0x180)))
# search strings in first 0x1000
$b = [MQ]::Read($h, $obj, 0x1000)
$sb2 = New-Object System.Text.StringBuilder
$i = 0
while ($i -lt $b.Length) {
  if ($b[$i] -ge 32 -and $b[$i] -lt 127) { $j = $i; while ($j -lt $b.Length -and $b[$j] -ge 32 -and $b[$j] -lt 127) { $j++ }; if ($j - $i -ge 3) { [void]$sb2.Append("[" + [System.Text.Encoding]::ASCII.GetString($b, $i, $j - $i) + "]") }; $i = $j } else { $i++ }
}
W ("strings: " + $sb2.ToString())
