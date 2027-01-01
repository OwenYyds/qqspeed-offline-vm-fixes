$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LR3 {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint acc, bool inh, int pid);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr hp, IntPtr addr, byte[] buf, int sz, out IntPtr rd);
 [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
 public static byte[] Read(IntPtr hp, long addr, int n){ var b=new byte[n]; IntPtr rd; if(!ReadProcessMemory(hp,(IntPtr)addr,b,n,out rd)) return null; return b; }
}
"@
$g=Get-Process -Name GameApp -ErrorAction SilentlyContinue | Sort-Object StartTime -Descending | Select-Object -First 1
if(!$g){ 'NO GameApp'; exit }
"pid=$($g.Id) responding=$($g.Responding) ws=$([math]::Round($g.WorkingSet64/1MB))MB threads=$($g.Threads.Count)"
$tk=$null; foreach($m in $g.Modules){ if($m.ModuleName -ieq 'Top-Kart.dll'){ $tk=$m; break } }
if(!$tk){ 'NO Top-Kart module'; exit }
$tb=$tk.BaseAddress.ToInt64(); "TopKart base=0x$($tb.ToString('X'))"
$hp=[LR3]::OpenProcess(0x0410,$false,$g.Id)
function U32($b,$o){ [BitConverter]::ToUInt32($b,$o) }
function U64($b,$o){ [BitConverter]::ToInt64($b,$o) }
function Hex($v){ "0x$($v.ToString('X'))" }
$cg=U64 ([LR3]::Read($hp,$tb+0x2134038,8)) 0
$rnd=U64 ([LR3]::Read($hp,$cg+0x18,8)) 0
"cg=$(Hex $cg) rnd=$(Hex $rnd)"
$c=[LR3]::Read($hp,$cg,0x1300)
if(!$c){ 'cg read failed'; exit }
"CG c4d=0x$('{0:X2}' -f $c[0xc4d]) state2c8=$(U32 $c 0x2c8) a8=$(U32 $c 0xa8) 1138=$(U32 $c 0x1138)"
foreach($f in 0x18,0x1d8,0x30,0x48,0x530,0x628){ "CG+$(('0x{0:X}' -f $f))=0x$((U64 $c $f).ToString('X'))" }
$c30=U64 $c 0x30; $n30=[BitConverter]::ToUInt16($c,0x3a); $c48=U64 $c 0x48; $n48=[BitConverter]::ToUInt16($c,0x52)
"CG arrays: n30=$n30 ptr=$(Hex $c30), n48=$n48 ptr=$(Hex $c48)"
foreach($ai in @(@('a30',$c30,$n30),@('a48',$c48,$n48))){
 $an=$ai[0]; $ap=[long]$ai[1]; $cnt=[int]$ai[2]
 if($ap -gt 0x10000 -and $cnt -gt 0){
  $lim=[Math]::Min($cnt,12); $ab=[LR3]::Read($hp,$ap,$lim*8)
  if($ab){ for($i=0;$i -lt $lim;$i++){
   $p=U64 $ab ($i*8); $line="  $an[$i]=$(Hex $p)"
   if($p -gt 0x10000){ $ob=[LR3]::Read($hp,$p,0x80); if($ob){ $vt=U64 $ob 0; $line+=" vt=$(Hex $vt) +0x0..0x30="; for($k=0;$k -le 0x30;$k+=8){ $line+=((U64 $ob $k).ToString('X2'))+' ' } } }
   $line
  } }
 }
}
$r=[LR3]::Read($hp,$rnd,0x1000)
if(!$r){ 'rnd read failed'; exit }
foreach($f in 0x170,0x174,0x178,0x17c,0x700,0x704,0x9c,0xa0,0xa4,0xa8,0xac,0xb0,0xb1,0xde2,0x700,0xb68){ "RND+$(('0x{0:X}' -f $f)) u32=$(U32 $r $f) byte=0x$('{0:X2}' -f $r[$f])" }
foreach($f in 0x210,0x610,0x620,0x628,0xa30,0xa38,0xa98,0xae0,0xb50,0xd90,0xdd8,0xdf0){ $v=U64 $r $f; "RND+$(('0x{0:X}' -f $f))=0x$($v.ToString('X'))" }
$a=[long](U64 $r 0xa38)
if($a -gt 0x10000){ $o=[LR3]::Read($hp,$a,0x180); if($o){ $vt=U64 $o 0; "OBJ a38=$(Hex $a) vt=$(Hex $vt)"; for($k=0;$k -lt 0x100;$k+=0x20){ $s=@(); for($j=0;$j -lt 0x20;$j+=8){$s+=(U64 $o ($k+$j)).ToString('X')}; "  +$('{0:X2}' -f $k): $($s -join ' ')" }; $vv=[LR3]::Read($hp,$vt,0x120); if($vv){ for($j=0;$j -lt 0x120;$j+=8){ "  vt+$('{0:X2}' -f $j)=0x$((U64 $vv $j).ToString('X'))" } } } }
$p530=[long](U64 $c 0x530)
if($p530 -gt 0x10000){ $o=[LR3]::Read($hp,$p530,0x80); if($o){ "OBJ cg530=$(Hex $p530) vt=$(Hex (U64 $o 0)) +8=$(Hex (U64 $o 8)) +10=$(Hex (U64 $o 0x10))" } }
[LR3]::CloseHandle($hp)|Out-Null
