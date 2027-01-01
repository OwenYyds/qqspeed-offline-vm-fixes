$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LIL { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LIL]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
"PID=$($g.Id) base=0x$($tb.ToString('X'))"
foreach($e in @(@('E00',0x241d148),@('E01',0x241d374),@('E02',0x241d584),@('E03',0x241d798),@('E04',0x241d7b8),@('E05',0x241d7d0),@('E06',0x241d7e8),@('E07',0x241d800),@('E08',0x241d818),@('E09',0x241d830),@('E0A',0x241d848),@('E0B',0x241d860),@('E0C',0x241d878),@('E0D',0x241d890),@('E0E',0x241d8a8),@('E0F',0x241d8c0),@('E10',0x241d8d8),@('E11',0x241d8f0),@('E12',0x241db0c),@('E13',0x241dd1c),@('E14',0x241df2c))){
 $nm=$e[0];$rva=[long]$e[1];$b=[LIL]::R($hp,$tb+$rva,16);if(!$b){"$nm unreadable";continue};$flag=$b[0];$head=U64 $b 8
 "$nm flag=$flag head=0x$($head.ToString('X'))"
 if($head){$done=New-Object 'System.Collections.Generic.HashSet[long]';$p=$head;for($i=0;$i -lt 24;$i++){if(!$done.Add([long]$p)){break};$h=[LIL]::R($hp,[long]$p,0x20);if(!$h){break};$next=U64 $h 0;$prev=U64 $h 8;$obj=U64 $h 16;$dis=$h[24];"  node[$i] p=0x$($p.ToString('X')) next=0x$($next.ToString('X')) prev=0x$($prev.ToString('X')) obj=0x$($obj.ToString('X')) dis=$dis";if($obj){$o=[LIL]::R($hp,[long]$obj,8);if($o){$vt=U64 $o 0;"    obj.vtRVA=0x$(($vt-$tb).ToString('X'))"}};if([long]$next -eq [long]$head -or $next -eq 0){break};$p=$next}}
}
