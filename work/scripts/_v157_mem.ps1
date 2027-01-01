Add-Type @"
using System; using System.Runtime.InteropServices;
public class MEMR {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, uint pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static byte[] Read(IntPtr h, ulong addr, int n) {
    byte[] b = new byte[n]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr((long)addr), b, new IntPtr(n), out r)) return null;
    return b;
  }
  public static string Hex(byte[] b) { if (b==null) return "READ_FAIL"; return BitConverter.ToString(b).Replace("-","").ToLower(); }
}
"@
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { 'NO GAMEAPP'; exit }
$mod = $gp.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
if (-not $mod) { 'NO TOPKART'; exit }
$base = [uint64]$mod.BaseAddress.ToInt64()
"pid=$($gp.Id) tkbase=0x$($base.ToString('x'))"
$h = [MEMR]::OpenProcess(0x0410, $false, [uint32]$gp.Id)
if ($h -eq [IntPtr]::Zero) { 'OPEN_FAIL'; exit }
function ReadMemQ {
  param([string]$name, [uint64]$addr, [int]$n)
  $b = [MEMR]::Read($h, $addr, $n)
  $off = $addr - $base
  $hex = [MEMR]::Hex($b)
  Write-Output ("{0} @+0x{1:x} : {2}" -f $name, $off, $hex)
}
ReadMemQ 'tabA_hdr' ($base + 0x22055f2) 32
ReadMemQ 'tabB12_hdr' ($base + 0x224cdd0) 32
ReadMemQ 'tabLev_hdr' ($base + 0x2253f38) 32
ReadMemQ 'tabC_hdr' ($base + 0x225b0a0) 32
ReadMemQ 'so_ptr' ($base + 0x22622a8) 8
ReadMemQ 'cdc_ptr' ($base + 0x216b2f0) 8
$sob = [MEMR]::Read($h, $base + 0x22622a8, 8)
if ($sob -ne $null) {
  $so = [BitConverter]::ToUInt64($sob, 0)
  "so=0x$($so.ToString('x'))"
  RD 'so_ad97c' ($so + 0xad97c) 64
  RD 'so_15b260' ($so + 0x15b260) 64
  RD 'so_8' ($so + 8) 64
  RD 'so_208b4a' ($so + 0x208b4a) 64
}
$cdcb = [MEMR]::Read($h, $base + 0x216b2f0, 8)
if ($cdcb -ne $null) {
  $cdc = [BitConverter]::ToUInt64($cdcb, 0)
  "cdc=0x$($cdc.ToString('x'))"
  RD 'cdc_aa22' ($cdc + 0xaa22) 16
}
# dump first records of tabA (row0 head) and tabB12 rec0 head and tabLev rec0 head
ReadMemQ 'tabA_row0' ($base + 0x22055f4) 64
ReadMemQ 'tabB12_rec0' ($base + 0x224cdd4) 64
ReadMemQ 'tabLev_rec0' ($base + 0x2253f3c) 64
ReadMemQ 'tabC_rec0' ($base + 0x225b0a4) 64
[MEMR]::CloseHandle($h) | Out-Null
'memread done'
