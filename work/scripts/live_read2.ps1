$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LR2 {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] Read(IntPtr hp, long addr, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)addr,b,n,out rd)) return null; return b; }
}
"@
$out=@()
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
$out += "pid=$($g.Id) responding=$($g.Responding) title=$($g.MainWindowTitle)"
$mods=@(); foreach($m in $g.Modules){ $mods += [pscustomobject]@{n=$m.ModuleName;b=$m.BaseAddress.ToInt64();s=$m.ModuleMemorySize} }
function ModOf([long]$a){ foreach($m in $mods){ if($a -ge $m.b -and $a -lt ($m.b+$m.s)){ return ("{0}+0x{1:X}" -f $m.n,($a-$m.b)) } }; return ("0x{0:X}" -f $a) }
$hp=[LR2]::OpenProcess(0x0410,$false,$g.Id)
$tk=$mods | Where-Object {$_.n -ieq 'Top-Kart.dll'} | Select-Object -First 1
$cg=[BitConverter]::ToInt64([LR2]::Read($hp,$tk.b+0x2134038,8),0)
$o=[LR2]::Read($hp,$cg,0x1300); $rnd=[BitConverter]::ToInt64($o,0x18)
$r=[LR2]::Read($hp,$rnd,0x1000)
$out += ("cg=0x{0:X} rnd=0x{1:X}" -f $cg,$rnd)
foreach($f in 0x210,0xae0,0xd90,0xa98,0xa30,0xb50,0xdd8,0xdf0){ $p=[BitConverter]::ToInt64($r,$f); $out += ("rnd+0x{0:X}=0x{1:X} {2}" -f $f,$p,(ModOf $p)) }
foreach($f in 0xb68,0xde2,0x700,0x170,0xa8){ $out += ("rnd+0x{0:X} dword={1} word={2} byte={3}" -f $f,[BitConverter]::ToUInt32($r,$f),[BitConverter]::ToUInt16($r,$f),$r[$f]) }
$objs=@()
foreach($f in 0x210,0xae0,0xd90,0xa98,0xa30,0xb50){
 $p=[BitConverter]::ToInt64($r,$f); if($p -gt 0x10000){ $objs += [pscustomobject]@{name=("rnd+0x{0:X}" -f $f);p=$p} }
}
foreach($ob in $objs){
 $b=[LR2]::Read($hp,$ob.p,0x180); if(!$b){ $out += "$($ob.name) 0x$($ob.p.ToString('X')) read fail"; continue }
 $vt=[BitConverter]::ToInt64($b,0); $out += ("--- {0}=0x{1:X} vt=0x{2:X} {3}" -f $ob.name,$ob.p,$vt,(ModOf $vt))
 if($ob.name -ne 'rnd+0x210'){ continue }
 $v=[LR2]::Read($hp,$vt,0x1a0)
 if($v){
  for($off=0;$off -lt 0x180;$off+=8){ $fn=[BitConverter]::ToInt64($v,$off); $out += ("  vt+0x{0:X}=0x{1:X} {2}" -f $off,$fn,(ModOf $fn)) }
 } else { $out += '  vt read fail' }
 # dump first 0x180 bytes hex qwords
 for($off=0;$off -lt 0x180;$off+=0x20){ $s=@(); for($i=0;$i -lt 0x20;$i+=8){ $q=[BitConverter]::ToInt64($b,$off+$i); $s += ("0x{0:X}" -f $q) }; $out += ("  obj+0x{0:X}: {1}" -f $off,($s -join ' ')) }
}
[LR2]::CloseHandle($hp)|Out-Null
# copy current render.log latest
Copy-Item -LiteralPath 'C:\Windows\Temp\render.log' -Destination '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live2_render.log' -Force -ErrorAction SilentlyContinue
$out | Set-Content -LiteralPath '\\Mac\Home\Downloads\PJs\TXtrash\work\evidence\live2_out.txt' -Encoding UTF8
$out
