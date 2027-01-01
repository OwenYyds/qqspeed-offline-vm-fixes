$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LR6 {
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
$hp=[LR6]::OpenProcess(0x0410,$false,$g.Id)
function U32($b,$o){ [BitConverter]::ToUInt32($b,$o) }
function I32($b,$o){ [BitConverter]::ToInt32($b,$o) }
function U64($b,$o){ [BitConverter]::ToInt64($b,$o) }
$cg=U64 ([LR6]::Read($hp,$tb+0x2134038,8)) 0

foreach($oo in 0x23e1720,0x2403be8,0x2403c70,0x24034d0,0x2403420,0x2403be0,0x2403c58,0x216b590,0x216b308,0x1f72638,0x216b300,0x216b2f0,0x2403360){
 $bb=[LR6]::Read($hp,$tb+$oo,8)
 if($bb){$qv=U64 $bb 0; $line=("G +0x{0:X}=0x{1:X}" -f $oo,$qv); if($qv -gt 0x10000){$ob=[LR6]::Read($hp,$qv,0x20); if($ob){$vt=U64 $ob 0;$line+=(" vt=0x{0:X}" -f $vt);$vb=[LR6]::Read($hp,$vt,0x50);if($vb){$line+=(" vt0=0x{0:X}" -f (U64 $vb 0));for($jj=8;$jj -lt 0x48;$jj+=8){$ff=U64 $vb $jj;if($ff -gt $tb -and $ff -lt $tb+0x2a30000){$line+=(" +{0:X}=tk+0x{1:X}" -f $jj,($ff-$tb))}}}}}; $line}
}
"LISTHEAD around global23e1720+188"
$g0=U64 ([LR6]::Read($hp,$tb+0x23e1720,8)) 0; if($g0 -gt 0x10000){$p1=U64 ([LR6]::Read($hp,$g0+0x188,8)) 0; "g0=0x$($g0.ToString('X')) p188=0x$($p1.ToString('X'))";if($p1 -gt 0x10000){$h=U64 ([LR6]::Read($hp,$p1,8)) 0;"head=0x$($h.ToString('X'))";$q=$h;for($ii=0;$ii -lt 6 -and $q -gt 0x10000;$ii++){$nb=[LR6]::Read($hp,$q,0x18);if(!$nb){break};$next=U64 $nb 0;$val=U64 $nb 0x10;$vvt=0;if($val -gt 0x10000){$obv=[LR6]::Read($hp,$val,8);if($obv){$vvt=U64 $obv 0}};"node[$ii]=0x$($q.ToString('X')) next=0x$($next.ToString('X')) val=0x$($val.ToString('X')) vt=0x$($vvt.ToString('X'))";if($next -eq $h){break};$q=$next}}}

function DumpV($label,$vt){$vb=[LR6]::Read($hp,$vt,0x80);if(!$vb){"$label vt readfail";return};$ar=@();for($k=0;$k -lt 0x70;$k+=8){$fn=U64 $vb $k;if($fn -gt $tb -and $fn -lt $tb+0x2a30000){$ar+=("+{0:X}=tk+0x{1:X}" -f $k,($fn-$tb))}};"$label vtRVA=0x$((($vt)-$tb).ToString('X')) $($ar -join ' ')"}
DumpV 'G0' 0x7FFB8AADF1D0
DumpV 'CALLBACK' 0x7FFB8AADD7F8
DumpV 'G2403420' 0x7FFB8AB16C70
DumpV 'G216B300' 0x7FFB8ABDBB20
DumpV 'G216B2F0' 0x7FFB8ABDD398
DumpV 'G2403360' 0x7FFB8AB75360


function RName($vt){$cb=[LR6]::Read($hp,$vt-8,8);if(!$cb){return 'colfail'};$col=U64 $cb 0;$cd=[LR6]::Read($hp,$col,0x20);if(!$cd){return 'colreadfail'};$td=U64 $cd 0x10;$tb2=[LR6]::Read($hp,$td,0x200);if(!$tb2){return 'tdfail'};$z=[Array]::IndexOf($tb2,[byte]0,0x10);if($z -lt 0){$z=$tb2.Length};return [Text.Encoding]::ASCII.GetString($tb2,0x10,$z-0x10)}
foreach($pair in @(@('G0',0x7FFB8AADF1D0),@('CALLBACK',0x7FFB8AADD7F8),@('G2403420',0x7FFB8AB16C70),@('G216B300',0x7FFB8ABDBB20),@('G216B2F0',0x7FFB8ABDD398),@('G2403360',0x7FFB8AB75360))){"RTTI $($pair[0])=$(RName $pair[1])"}


"UIROOT probe"
$uib=[LR6]::Read($hp,$tb+0x2171380,8);if($uib){$ui=U64 $uib 0;$uo=[LR6]::Read($hp,$ui,0xc88);if($uo){"uiroot=0x$($ui.ToString('X')) vt=0x$((U64 $uo 0).ToString('X')) vtRVA=0x$(((U64 $uo 0)-$tb).ToString('X'))";foreach($of in 0x8,0x90,0x96c,0x970,0x974,0x978,0x97c,0x980,0x984,0x988,0x98c,0x990,0xa00,0xa10){$vv=U64 $uo $of;"  +0x$($of.ToString('X'))=0x$($vv.ToString('X'))"};$uvt=U64 $uo 0;$uvb=[LR6]::Read($hp,$uvt,0x400);if($uvb){$a=@();for($k=0;$k -lt 0x3c0;$k+=8){$fn=U64 $uvb $k;if($fn -gt $tb -and $fn -lt $tb+0x2a30000){$a+=("+0x{0:X}=tk+0x{1:X}" -f $k,($fn-$tb))}};"UI VT: $($a -join ' ')"}}}


$qvt=0x7FFB8AB16C70;$qv=[LR6]::Read($hp,$qvt,0x140);if($qv){$ar=@();for($k=0x68;$k -lt 0x130;$k+=8){$fn=U64 $qv $k;$desc=if($fn -gt $tb -and $fn -lt $tb+0x2a30000){"tk+0x$((($fn-$tb)).ToString('X'))"}else{"0x$($fn.ToString('X'))"};$ar+=("+0x{0:X}={1}" -f $k,$desc)};"G2403420 EXTRA: $($ar -join ' ')"}
$g2=[LR6]::Read($hp,0xA8C33860,0x200);if($g2){$ar=@();for($k=0;$k -lt 0x180;$k+=8){$x=U64 $g2 $k;if($x -ne 0){$desc=if($x -gt $tb -and $x -lt $tb+0x2a30000){"tk+0x$((($x-$tb)).ToString('X'))"}else{"0x$($x.ToString('X'))"};$ar+=("+0x{0:X}={1}" -f $k,$desc)}};"G2403420 FIELDS: $($ar -join ' ')"}


"CGRP"
$cb=[LR6]::Read($hp,$tb+0x2134038,8);if($cb){$cg=U64 $cb 0;$co=[LR6]::Read($hp,$cg,0x300);if($co){"cg=0x$($cg.ToString('X')) vtRVA=0x$(((U64 $co 0)-$tb).ToString('X'))";$sv=U64 $co 0x1d8;"cg+1d8=0x$($sv.ToString('X')) svRVA=0x$(($sv-$tb).ToString('X'))";$svb=[LR6]::Read($hp,$sv,0x500);if($svb){foreach($of in 0x170,0x450){$ff=U64 $svb $of;"  subvt+0x$($of.ToString('X'))=0x$($ff.ToString('X')) RVA=0x$(($ff-$tb).ToString('X'))"}}}}
$lgb=[LR6]::Read($hp,$tb+0x2403c58,8);$lgp=if($lgb){U64 $lgb 0}else{0};$lc=[LR6]::Read($hp,$lgp,0x40);if($lc){$ar=@();for($k=0;$k -lt 0x40;$k+=8){$ar+=("+{0:X}=0x{1:X}" -f $k,(U64 $lc $k))};"LISTOWNER $($ar -join ' ')";$head=U64 $lc 0;$hb=[LR6]::Read($hp,$head,0x40);if($hb){$ar=@();for($k=0;$k -lt 0x40;$k+=8){$ar+=("+{0:X}=0x{1:X}" -f $k,(U64 $hb $k))};"HEADOBJ $($ar -join ' ')";$q=U64 $hb 0;$seen=@{};for($ii=0;$ii -lt 12 -and $q -gt 0x10000 -and !$seen.ContainsKey($q);$ii++){$seen[$q]=$true;$nb=[LR6]::Read($hp,$q,0x40);if(!$nb){break};$ar=@();for($k=0;$k -lt 0x40;$k+=8){$ar+=("+{0:X}=0x{1:X}" -f $k,(U64 $nb $k))};"NODE[$ii]=$($ar -join ' ')";$q=U64 $nb 0;if($q -eq $head){break}}}}

[LR6]::CloseHandle($hp)|Out-Null
