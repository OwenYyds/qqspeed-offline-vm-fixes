Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUC { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
$g=Get-Process GameApp|Sort StartTime -Descending|Select -First 1;$hp=[LUC]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
function U32($b,$o){[BitConverter]::ToUInt32($b,$o)}
function X($v){'0x'+([uint64]$v).ToString('X')}
$rb=[LUC]::R($hp,$tb+0x2171380,8);$root=U64 $rb 0;$o=[LUC]::R($hp,$root,0xc88)
Write-Output ("pid={0} base={1} root={2} vtRVA={3} flags={4}" -f $g.Id,(X $tb),(X $root),(X ((U64 $o 0)-$tb)),(X (U32 $o 0x5f0)))
function DumpObj($nm,$p,$b){ Write-Output ("{0} p={1} vtRVA={2} flags={3} q318={4} d320={5} d770={6} q30={7}" -f $nm,(X $p),(X ((U64 $b 0)-$tb)),(X (U32 $b 0x5f0)),(X (U64 $b 0x318)),(U32 $b 0x320),(X (U32 $b 0x770)),(X (U64 $b 0x30)));$q=U64 $b 0x318;if($q -ne 0){$cb=[LUC]::R($hp,[long]$q,0x180);if($cb){Write-Output ("  clip vtRVA={0} b132={1} b133={2} d130={3}" -f (X ((U64 $cb 0)-$tb)),$cb[0x132],$cb[0x133],(X (U32 $cb 0x130)))} } }
DumpObj 'ROOT' $root $o
$beg=U64 $o 0x38;$end=U64 $o 0x40;$n=[int](($end-$beg)/8);$arr=[LUC]::R($hp,[long]$beg,$n*8);for($i=0;$i -lt $n;$i++){ $p=U64 $arr ($i*8);$b=[LUC]::R($hp,[long]$p,0xc88);if($b){$fl=U32 $b 0x5f0;if($fl -band 0x80){DumpObj ("CH[$i] d634={0} d638={1} d640={2} d63c={3}" -f (U32 $b 0x634),(U32 $b 0x638),(U32 $b 0x640),(U32 $b 0x63c)) $p $b}}}
