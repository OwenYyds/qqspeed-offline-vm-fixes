Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text;
public class M {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(int a, bool b, int pid);
  [DllImport("psapi.dll")] public static extern bool EnumProcessModules(IntPtr h, IntPtr[] m, int cb, out int need);
  [DllImport("psapi.dll", CharSet=CharSet.Unicode)] public static extern int GetModuleBaseName(IntPtr h, IntPtr m, StringBuilder sb, int n);
  [DllImport("psapi.dll")] public static extern uint GetModuleFileNameEx(IntPtr h, IntPtr m, StringBuilder sb, int n);
  [DllImport("psapi.dll")] public static extern bool GetModuleInformation(IntPtr h, IntPtr m, out MODINFO mi, int cb);
  [StructLayout(LayoutKind.Sequential)] public struct MODINFO { public IntPtr baseAddr; public uint size; public IntPtr entry; }
}
"@
$p = Get-Process GameApp -ErrorAction SilentlyContinue
if(-not $p){ "no GameApp"; return }
"pid=" + $p.Id
$h = [M]::OpenProcess(0x410, $false, $p.Id)
if($h -eq [IntPtr]::Zero){ "OpenProcess failed"; return }
$arr = New-Object 'IntPtr[]' 1024
$need = 0
$ok = [M]::EnumProcessModules($h, $arr, $arr.Length * [IntPtr]::Size, [ref]$need)
"Enum ok=$ok need=$need"
$n = [int]($need / [IntPtr]::Size)
$targets = @(0x7FFBA84C6F48L, 0x7FFBA832B880L, 0x7FFBA8329E20L)
for($i=0; $i -lt $n; $i++){
  $mi = New-Object M+MODINFO
  [void][M]::GetModuleInformation($h, $arr[$i], [ref]$mi, [System.Runtime.InteropServices.Marshal]::SizeOf($mi))
  $sb = New-Object System.Text.StringBuilder 260
  [void][M]::GetModuleBaseName($h, $arr[$i], $sb, 520)
  $base = $mi.baseAddr.ToInt64(); $end = $base + $mi.size
  $nm = $sb.ToString()
  foreach($t in $targets){ if($t -ge $base -and $t -lt $end){ ("HIT {0:X} in {1} base={2:X} size={3:X} off={4:X}" -f $t, $nm, $base, $mi.size, ($t-$base)) } }
  if($nm -match 'GameApp|Top-Kart|Network\.dll|libtcmalloc|version\.dll|d3d9|dxgi'){ ("MOD {0} base={1:X} size={2:X}" -f $nm, $base, $mi.size) }
}
