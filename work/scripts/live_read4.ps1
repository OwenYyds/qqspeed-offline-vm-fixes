$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LR4 {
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
$tb=$tk.BaseAddress.ToInt64(); $ts=$tk.ModuleMemorySize; "TopKart base=0x$($tb.ToString('X')) size=0x$($ts.ToString('X'))"
$hp=[LR4]::OpenProcess(0x0410,$false,$g.Id)
function U32($b,$o){ [BitConverter]::ToUInt32($b,$o) }
function I32($b,$o){ [BitConverter]::ToInt32($b,$o) }
function U16($b,$o){ [BitConverter]::ToUInt16($b,$o) }
function U64($b,$o){ [BitConverter]::ToInt64($b,$o) }
function Hex($v){ "0x$($v.ToString('X'))" }
$cg=U64 ([LR4]::Read($hp,$tb+0x2134038,8)) 0
$rnd=U64 ([LR4]::Read($hp,$cg+0x18,8)) 0
"cg=$(Hex $cg) rnd=$(Hex $rnd)"
$c=[LR4]::Read($hp,$cg,0x1300)
$r=[LR4]::Read($hp,$rnd,0x1000)
if(!$c -or !$r){ 'read cg/rnd failed'; exit }

"--- vtable pointers found inside cg[0..0x1300) ---"
$want=$tb+0x199cab0
for($o=0;$o -le 0x12f8;$o+=8){ $v=U64 $c $o; if($v -eq $want -or ($v -ge ($tb+0x1993000) -and $v -lt ($tb+0x1f58000))){ "  cg+$(('0x{0:X}' -f $o))=$(Hex $v) rva=$(('0x{0:X}' -f ($v-$tb)))" } }
"--- vtable pointers found inside rnd[0..0x1000) ---"
for($o=0;$o -le 0xff8;$o+=8){ $v=U64 $r $o; if($v -eq $want -or ($v -ge ($tb+0x1993000) -and $v -lt ($tb+0x1f58000))){ "  rnd+$(('0x{0:X}' -f $o))=$(Hex $v) rva=$(('0x{0:X}' -f ($v-$tb)))" } }
"--- rnd+a30 object ---"
$p=U64 $r 0xa30; "ptr=$(Hex $p) a38=$(Hex (U64 $r 0xa38)) a40=$(Hex (U64 $r 0xa40))"
if($p -gt 0x10000){
 $o=[LR4]::Read($hp,$p,0x300)
 if($o){ $vt=U64 $o 0; "vt=$(Hex $vt) rva=$(('0x{0:X}' -f ($vt-$tb)))"; for($k=0;$k -lt 0x300;$k+=0x20){$s=@();for($j=0;$j -lt 0x20;$j+=8){$s+=(U64 $o ($k+$j)).ToString('X')}; "  +$('{0:03X}' -f $k): $($s -join ' ')"} 
  if($vt -ge $tb -and $vt -lt ($tb+$ts)){ $vv=[LR4]::Read($hp,$vt,0x220); if($vv){ "vtable entries:"; for($j=0;$j -lt 0x220;$j+=8){ $v=U64 $vv $j; if($v -ne 0){ "  vt+$('{0:03X}' -f $j)=$(Hex $v) rva=$(('0x{0:X}' -f ($v-$tb)))" } } } }
 }
}
"--- RTTI COL candidates ---"
foreach($rva in 0x2152440,0x2152460,0x21524d0){
 $b=[LR4]::Read($hp,$tb+$rva,0x40); if(!$b){ "col $(('0x{0:X}' -f $rva)) read failed"; continue }
 $sig=U32 $b 0; $td=U32 $b 0xc; "col=$(('0x{0:X}' -f $rva)) sig=$(Hex $sig) typeRva=$(Hex $td)"
 if($td -gt 0 -and $td -lt $ts){ $d=[LR4]::Read($hp,$tb+$td,0x120); if($d){ $sb=@(); for($i=0x10;$i -lt $d.Length;$i++){ if($d[$i] -eq 0){break}; $sb+=$d[$i] }; "  name="+[Text.Encoding]::ASCII.GetString([byte[]]$sb) } }
}
"--- cg+530 object ---"
$p530=U64 $c 0x530
if($p530 -gt 0x10000){ $o=[LR4]::Read($hp,$p530,0x100); if($o){ "obj=$(Hex $p530) vt=$(Hex (U64 $o 0)) rva=$(('0x{0:X}' -f ((U64 $o 0)-$tb)))"; for($k=0;$k -lt 0x100;$k+=0x20){$s=@();for($j=0;$j -lt 0x20;$j+=8){$s+=(U64 $o ($k+$j)).ToString('X')}; "  +$('{0:02X}' -f $k): $($s -join ' ')"} } }
[LR4]::CloseHandle($hp)|Out-Null
