Add-Type @"
using System; using System.Runtime.InteropServices;
public class MEMR3 {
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
$mod = $gp.Modules | Where-Object { $_.ModuleName -eq 'Top-Kart.dll' } | Select-Object -First 1
$base = [uint64]$mod.BaseAddress.ToInt64()
$h = [MEMR3]::OpenProcess(0x0410, $false, [uint32]$gp.Id)
function Q($a){ $b=[MEMR3]::Read($h,$a,8); if($b -eq $null){return 0}; return [BitConverter]::ToUInt64($b,0) }
$mgr = 0x9bf80b8
$vt = Q $mgr
"mgr=0x$($mgr.ToString('x')) vt=0x$($vt.ToString('x'))"
for($o=0;$o -le 0x90;$o+=8){ $v=Q ($vt+$o); "vt+0x$($o.ToString('x'))=0x$($v.ToString('x'))" }
$v78 = Q ($vt+0x78)
"vt78 rva=0x$((($v78 - $base)).ToString('x'))"
$hdr=[MEMR3]::Read($h, $mgr+0x128, 32)
"mgr+0x128=" + [BitConverter]::ToString($hdr).Replace('-','')
[MEMR3]::CloseHandle($h) | Out-Null
