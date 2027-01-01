Add-Type @"
using System; using System.Runtime.InteropServices;
public class MEMR2 {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, uint pid);
  [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static byte[] Read(IntPtr h, ulong addr, int n) {
    byte[] b = new byte[n]; IntPtr r;
    if (!ReadProcessMemory(h, new IntPtr((long)addr), b, new IntPtr(n), out r)) return null;
    return b;
  }
}
"@
$gp = Get-Process -Name GameApp -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $gp) { 'NO GAMEAPP'; exit }
$mod = $gp.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
$base = [uint64]$mod.BaseAddress.ToInt64()
$h = [MEMR2]::OpenProcess(0x0410, $false, [uint32]$gp.Id)
"pid=$($gp.Id) tkbase=0x$($base.ToString('x')) h=$($h.ToInt64())"
function DumpTo([string]$name, [uint64]$addr, [int]$n) {
  $b = [MEMR2]::Read($h, $addr, $n)
  if ($b -eq $null) { Write-Output "$name READ_FAIL"; return }
  $tmp = "C:\Windows\Temp\$name.bin"
  [IO.File]::WriteAllBytes($tmp, $b)
  Copy-Item -LiteralPath $tmp -Destination "\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\v157_$name.bin" -Force
  Write-Output ("$name dumped {0} bytes" -f $b.Length)
}
$t1 = [uint64]($base + 0x22055f0)
DumpTo 'tabA' $t1 0x17d50
$t2 = [uint64]($base + 0x224cdd0)
DumpTo 'tabB12' $t2 0x7170
$t3 = [uint64]($base + 0x2253f38)
DumpTo 'tabLev' $t3 0x7170
$t4 = [uint64]($base + 0x225b0a0)
DumpTo 'tabC' $t4 0x7170
$sb = [MEMR2]::Read($h, $base + 0x22622a8, 8)
$so = [BitConverter]::ToUInt64($sb, 0)
"so=0x$($so.ToString('x'))"
$t5 = [uint64]($so + 0xad970)
DumpTo 'so_raw' $t5 0x8ae0
$t6 = [uint64]($so + 0x15b250)
DumpTo 'so_blk2' $t6 0x8ae0
$t7 = [uint64]($so + 0)
DumpTo 'so_blk3' $t7 0x8ae0
$t8 = [uint64]($so + 0x208b30)
DumpTo 'so_tail' $t8 0x100
[MEMR2]::CloseHandle($h) | Out-Null
'done'
