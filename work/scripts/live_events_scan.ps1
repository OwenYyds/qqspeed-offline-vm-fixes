$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LES { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function H($x){[Convert]::ToString([uint64]$x,16)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LES]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$rva=0x241d000
$buf=[LES]::R($hp,$tb+$rva,0x1000);"PID=$($g.Id) base=0x$(H $tb) buf=$($buf.Length)"
for($o=0;$o -le 0xff0;$o+=8){
 $p=U64 $buf ($o+8);if($p -lt 0x10000 -or $p -gt 0x7fffffffffff){continue}
 $h=[LES]::R($hp,[long]$p,0x18);if(!$h){continue};$nxt=U64 $h 0;$prv=U64 $h 8;$self=($nxt -eq $p -and $prv -eq $p);$n=0
 if(!$self){$cur=$nxt;for($i=0;$i -lt 40 -and $cur -ne 0 -and $cur -ne $p;$i++){
   $hn=[LES]::R($hp,[long]$cur,0x20);if(!$hn){$n+=1000;break};$obj=U64 $hn 0x10;$vt=0;if($obj){$ob=[LES]::R($hp,[long]$obj,8);if($ob){$vt=U64 $ob 0}}
   "  rva=0x$(H ($rva+$o)) flag=$($buf[$o]) head=0x$(H $p) node[$i]=0x$(H $cur) obj=0x$(H $obj) vtRel=$(H ([int64]$vt-[int64]$tb))";$checksum=0
   $n++;$cur=$nxt
 }}
 "RVA=0x$(H ($rva+$o)) flag=$($buf[$o]) head=0x$(H $p) self=$self nodes=$n"
}
