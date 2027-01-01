$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LRU {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] Read(IntPtr hp, long addr, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)addr,b,n,out rd)) return null; return b; }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){'NO GameApp';exit}
"pid=$($g.Id) responding=$($g.Responding) ws=$([math]::Round($g.WorkingSet64/1MB))MB threads=$($g.Threads.Count)"
$tk=$null;foreach($m in $g.Modules){if($m.ModuleName -ieq 'Top-Kart.dll'){$tk=$m;break}}
$tb=$tk.BaseAddress.ToInt64();"base=0x$($tb.ToString('X'))"
$hp=[LRU]::OpenProcess(0x410,$false,$g.Id)
function U64($b,$o){[BitConverter]::ToInt64($b,$o)}
$pb=[LRU]::Read($hp,$tb+0x216c2c8,8)
if(!$pb){"read pb fail";exit}
$p=U64 $pb 0;"global=0x$($p.ToString('X'))"
$ob=[LRU]::Read($hp,$p,0x600)
if(!$ob){"read obj fail";exit}
$vt=U64 $ob 0;"vt=0x$($vt.ToString('X')) RVA=0x$(($vt-$tb).ToString('X'))"
"FIELDS"
for($k=0;$k -lt 0x600;$k+=8){$x=U64 $ob $k;if($x -ne 0){$desc=if($x -gt $tb -and $x -lt $tb+0x2a30000){"tk+0x$(($x-$tb).ToString('X'))"}else{"0x$($x.ToString('X'))"};"+0x$($k.ToString('X'))=$desc"}}
$vb=[LRU]::Read($hp,$vt,0x300)
if($vb){"VT";for($k=0;$k -lt 0x300;$k+=8){$fn=U64 $vb $k;if($fn -gt $tb -and $fn -lt $tb+0x2a30000){"+0x$($k.ToString('X'))=tk+0x$(($fn-$tb).ToString('X'))"}}}
[LRU]::CloseHandle($hp)|Out-Null
