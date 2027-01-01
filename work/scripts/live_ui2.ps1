$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LUT {
 [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p);
 [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r);
 public static byte[] Read(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;}
}
"@
$g=Get-Process GameApp -ErrorAction SilentlyContinue|Sort StartTime -Descending|Select -First 1;if(!$g){'NO';exit}
$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$hp=[LUT]::OpenProcess(0x410,$false,$g.Id)
function U64($b,$o){[BitConverter]::ToInt64($b,$o)}
function Ptr([long]$a,[string]$l,[int]$n=0x120){if($a -le 0x10000){"$l=NULL";return};$b=[LUT]::Read($hp,$a,$n);if(!$b){"$l=0x$($a.ToString('X')) readfail";return};$vt=U64 $b 0;"$l=0x$($a.ToString('X')) vt=0x$($vt.ToString('X')) vtRVA=0x$(($vt-$tb).ToString('X'))";for($k=8;$k -lt $n;$k+=8){$x=U64 $b $k;if($x -ne 0){$d=if($x -gt $tb -and $x -lt $tb+0x2a30000){"tk+0x$(($x-$tb).ToString('X'))"}else{"0x$($x.ToString('X'))"};"  +0x$($k.ToString('X'))=$d"}};$vb=[LUT]::Read($hp,$vt,0x400);if($vb){$a2=@();for($k=0;$k -lt 0x3f0;$k+=8){$f=U64 $vb $k;if($f -gt $tb -and $f -lt $tb+0x2a30000){$a2+=("+0x{0:X}=tk+0x{1:X}" -f $k,($f-$tb))}};"  VT $($a2 -join ' ')"}}
"pid=$($g.Id) ws=$([math]::Round($g.WorkingSet64/1MB))MB"
$cgp=[LUT]::Read($hp,$tb+0x2134038,8);$cg=U64 $cgp 0;"cg=0x$($cg.ToString('X'))"
$rnd=U64 ([LUT]::Read($hp,$cg+0x18,8)) 0;"rnd=0x$($rnd.ToString('X'))"
$ac0=U64 ([LUT]::Read($hp,$rnd+0xac0,8)) 0;"rnd+ac0=0x$($ac0.ToString('X'))"
Ptr $rnd 'RND' 0x120
Ptr $ac0 'AC0' 0x160
$glob=U64 ([LUT]::Read($hp,$tb+0x216bf50,8)) 0;"G216bf50=0x$($glob.ToString('X'))"
Ptr $glob 'G216BF50' 0x400
