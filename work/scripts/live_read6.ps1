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
$mods=@(); foreach($m in $g.Modules){ try{$mods += [pscustomobject]@{n=$m.ModuleName;b=$m.BaseAddress.ToInt64();e=$m.BaseAddress.ToInt64()+$m.ModuleMemorySize}}catch{} }
$tk=$mods|Where-Object{$_.n -ieq 'Top-Kart.dll'}|Select-Object -First 1; if(!$tk){'NO TopKart';exit}; $tb=$tk.b
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}; function U64($b,$o){[BitConverter]::ToInt64($b,$o)}
function Fmt($v){ if($v -eq 0){return 'NULL'}; foreach($m in $mods){if($v -ge $m.b -and $v -lt $m.e){return ('{0}+0x{1:X}' -f $m.n,($v-$m.b))}}; return ('0x{0:X}' -f $v) }
function DumpObj($hp,$v,$label){ if($v -lt 0x10000){return}; $b=[LR6]::Read($hp,$v,0x220); if(!$b){"$label obj=$(Fmt $v) READFAIL";return}; $vt=U64 $b 0; "$label obj=$(Fmt $v) vt=$(Fmt $vt)"; $vtab=[LR6]::Read($hp,$vt,0x80); if($vtab){$s=@();for($i=0;$i -lt 0x50;$i+=8){$fn=U64 $vtab $i;$s += ("+{0:X}={1}" -f $i,(Fmt $fn))}; "  vt: $($s -join ' ') }; for($o=0;$o -lt 0x200;$o+=8){$q=U64 $b $o; if($q -gt 0x10000 -and $q -lt 0x7fffffffffff -and (($q -shr 32) -eq 0 -or ($q -shr 40) -eq 0x7f -or ($q -shr 48) -eq 0x7f)){ "  +0x{0:X}=0x{1:X} ({2})" -f $o,$q,(Fmt $q) }} }
$hp=[LR6]::OpenProcess(0x0410,$false,$g.Id)
$gv=@(0x23e1720,0x2403be8,0x2403c70,0x24034d0,0x2403420,0x2403be0,0x2403c58,0x216b590,0x216b308,0x1f72638,0x216b300,0x216b2f0,0x2403360,0x216b348,0x2134038,0x2171380)
foreach($o in $gv){$b=[LR6]::Read($hp,$tb+$o,8);if($b){$q=U64 $b 0;"G +0x{0:X}=0x{1:X} ({2})" -f $o,$q,(Fmt $q); DumpObj $hp $q ("  O")}else{"G +0x{0:X} READFAIL" -f $o}}
# linked list around [G23e1720+0x188]
$gb=[LR6]::Read($hp,$tb+0x23e1720,8); if($gb){$go=U64 $gb 0;$ob=[LR6]::Read($hp,$go+0x188,8); if($ob){$head=U64 $ob 0; $hq=$head; for($i=0;$i -lt 8 -and $hq -gt 0x10000;$i++){"LIST[$i] node=$(Fmt $hq)"; $nb=[LR6]::Read($hp,$hq,0x20);if(!$nb){break};$next=U64 $nb 0;$val=U64 $nb 0x10;"  next=$(Fmt $next) val=$(Fmt $val)";DumpObj $hp $val ("    L");$hq=$next; if($hq -eq $head){break}}}}
[LR6]::CloseHandle($hp)|Out-Null
