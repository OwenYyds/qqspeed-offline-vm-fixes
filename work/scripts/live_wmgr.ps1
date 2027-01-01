$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LWMG { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LWMG]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();$gb=[LWMG]::R($hp,$tb+0x2403278,8);$mgr=U64 $gb 0
"PID=$($g.Id) mgr=0x$($mgr.ToString('X'))"
$h=[LWMG]::R($hp,[long]$mgr,0x80);for($i=0;$i -lt 0x80;$i+=8){"+0x$('{0:X}' -f $i)=0x$((U64 $h $i).ToString('X'))"}
$beg=U64 $h 8;$end=U64 $h 0x10;$cnt=[int](($end-$beg)/8);"list beg=0x$($beg.ToString('X')) end=0x$($end.ToString('X')) count=$cnt"
if($cnt -gt 0 -and $cnt -lt 100){$arr=[LWMG]::R($hp,[long]$beg,$cnt*8);for($i=0;$i -lt $cnt;$i++){$p=U64 $arr ($i*8);"node[$i]=0x$($p.ToString('X'))";if($p){$o=[LWMG]::R($hp,[long]$p,0x40);if($o){" vt=0x$((U64 $o 0).ToString('X')) q0..7="+((0..7|%{'0x{0:X}' -f (U64 $o ($_*8))}) -join ' ')}}}}
