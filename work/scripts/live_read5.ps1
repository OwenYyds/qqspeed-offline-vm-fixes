$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LR5 {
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
$hp=[LR5]::OpenProcess(0x0410,$false,$g.Id)
function U32($b,$o){ [BitConverter]::ToUInt32($b,$o) }
function I32($b,$o){ [BitConverter]::ToInt32($b,$o) }
function U64($b,$o){ [BitConverter]::ToInt64($b,$o) }
$cg=U64 ([LR5]::Read($hp,$tb+0x2134038,8)) 0
$ga=U64 ([LR5]::Read($hp,$tb+0x216b348,8)) 0
"cg=0x$($cg.ToString('X')) gameapp_global=0x$($ga.ToString('X'))"
$gs=[LR5]::Read($hp,$tb+0x2402da0,96)
if($gs){ $gz=[Array]::IndexOf($gs,[byte]0); if($gz -lt 0){$gz=96}; "MODE-STRING@2402da0=[$([Text.Encoding]::ASCII.GetString($gs,0,$gz))] hex=$([BitConverter]::ToString($gs,0,[Math]::Min(32,$gs.Length)))" }
foreach($go in 0x216b300,0x2171380){ $gv=U64 ([LR5]::Read($hp,$tb+$go,8)) 0; "GLOBAL +0x$($go.ToString('X'))=0x$($gv.ToString('X'))"; if($gv -gt 0x10000){ $gb=[LR5]::Read($hp,$gv,0x100); if($gb){ $gvt=U64 $gb 0; "  vt=0x$($gvt.ToString('X'))"; $gvv=[LR5]::Read($hp,$gvt,0x100); if($gvv){ for($jj=0;$jj -lt 0x80;$jj+=8){ $fn=U64 $gvv $jj; if($fn -gt $tb -and $fn -lt $tb+0x3000000){ "  vt+0x$($jj.ToString('X'))=TopKart+0x$((($fn-$tb)).ToString('X'))" } } }; for($jj=0;$jj -lt 0x80;$jj+=8){ $val=U64 $gb $jj; if($val -gt 0x10000 -and $val -lt 0x7FFFFFFFFFFF){ $ss=[LR5]::Read($hp,$val,64); if($ss){ $z=[Array]::IndexOf($ss,[byte]0); if($z -lt 0){$z=64}; $txt=[Text.Encoding]::ASCII.GetString($ss,0,$z); if($txt -match '^[\x20-\x7e]{2,}$'){ "  obj+0x$($jj.ToString('X')) -> str [$txt]" } } } } } } }
$c=[LR5]::Read($hp,$cg,0x300)
if($c){
 "CG time fields 0x238..0x290:"
 for($o=0x238;$o -le 0x290;$o+=8){ "  +0x$($o.ToString('X')) q=0x$((U64 $c $o).ToString('X')) u32=$(U32 $c $o) i32=$(I32 $c $o)" }
 $p278=U64 $c 0x280; $p268=U64 $c 0x270; $p258=U64 $c 0x260
 foreach($pp in @($p278,$p268,$p258)){
  $cell=[LR5]::Read($hp,$pp,0x20)
  if($cell){ "  DEREF ptr=0x$($pp.ToString('X')) q0=0x$((U64 $cell 0).ToString('X')) u32=$(U32 $cell 0) q8=0x$((U64 $cell 8).ToString('X')) u32_8=$(U32 $cell 8)" } else { "  DEREF ptr=0x$($pp.ToString('X')) READ_FAIL" }
 }
 "CG state: c4d=$($c[0xc4d]) 2c8=$(U32 $c 0x2c8) a8=$(U32 $c 0xa8)"
}
if($ga -gt 0x10000){
 $a=[LR5]::Read($hp,$ga,0x600)
 if($a){
  $vt=U64 $a 0; "GA vt=0x$($vt.ToString('X')) RVA=0x$((U64 $a 0 - $vt).ToString('X'))"
  $v=[LR5]::Read($hp,$vt,0x220)
  if($v){ "GA vt+0x1d0=0x$((U64 $v 0x1d0).ToString('X')) RVA=0x$((U64 $v 0x1d0)-$tb).ToString('X')" }
  "GA first fields:"
  for($o=0;$o -lt 0x100;$o+=8){ "  +0x$($o.ToString('X')) q=0x$((U64 $a $o).ToString('X')) u32=$(U32 $a $o)" }
 }
}
[LR5]::CloseHandle($hp)|Out-Null
