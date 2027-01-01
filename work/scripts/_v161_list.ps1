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
"pid=$($gp.Id) tkbase=0x$($base.ToString('x'))"
function U64At($a) { $b=[MEMR2]::Read($h,$a,8); if($b -eq $null){return [uint64]0}; return [BitConverter]::ToUInt64($b,0) }
$g = U64At ($base + 0x2134038)
"global_182134038=0x$($g.ToString('x'))"
$mgr = $g + 0x1d8
$head = $mgr + 0x128
"mgr=0x$($mgr.ToString('x')) head=0x$($head.ToString('x'))"
$hdr=[MEMR2]::Read($h,$head,16)
"head16=" + [BitConverter]::ToString($hdr).Replace('-','')
$nxt = [BitConverter]::ToUInt64($hdr,0)
$i=0
while ($nxt -ne 0 -and $nxt -ne $head -and $i -lt 40) {
  $nb = [MEMR2]::Read($h,$nxt,0x40)
  if ($nb -eq $null) { "node 0x$($nxt.ToString('x')) read fail"; break }
  $obj = [BitConverter]::ToUInt64($nb,0x20)
  if ($obj -ne 0) {
    $ob = [MEMR2]::Read($h,$obj,0x9000)
    if ($ob -ne $null) {
      $t=[BitConverter]::ToInt32($ob,0x6b5c); $u=[BitConverter]::ToUInt32($ob,0x6ba8); $l=[BitConverter]::ToInt32($ob,0x80bc); $a=[BitConverter]::ToUInt32($ob,0x6aea)
      "node#$i node=0x$($nxt.ToString('x')) obj=0x$($obj.ToString('x')) type=$t uin=$u lev=$l f6aea=$a"
    } else { "node#$i obj=0x$($obj.ToString('x')) read fail" }
  } else { "node#$i node=0x$($nxt.ToString('x')) obj=NULL" }
  $nxt = [BitConverter]::ToUInt64($nb,0)
  $i++
}
"traverse end count=$i"
[MEMR2]::CloseHandle($h) | Out-Null
