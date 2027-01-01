$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LEP { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LEP]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
"PID=$($g.Id) base=0x$($tb.ToString('X'))"
foreach($rva in @(0x21891c8,0x241d7e8,0x241d7d0,0x241d7b8)){
 $b=[LEP]::R($hp,$tb+$rva,0x18);if(!$b){"$('0x{0:X}' -f $rva) unreadable";continue};$flag=$b[0];$head=U64 $b 8;"obj=TopKart+0x$('{0:X}' -f $rva) flag=$flag head=0x$($head.ToString('X'))"
 if($head){$done=New-Object 'System.Collections.Generic.HashSet[long]';$p=$head;for($i=0;$i -lt 64;$i++){if(!$done.Add([long]$p)){break};$h=[LEP]::R($hp,[long]$p,0x20);if(!$h){break};$next=U64 $h 0;$prev=U64 $h 8;$obj=U64 $h 16;$dis=$h[24];"  node[$i] p=0x$($p.ToString('X')) next=0x$($next.ToString('X')) prev=0x$($prev.ToString('X')) obj=0x$($obj.ToString('X')) dis=$dis";if($obj){$o=[LEP]::R($hp,[long]$obj,0x40);if($o){$vt=U64 $o 0;"    obj.vtRVA=0x$(($vt-$tb).ToString('X')) qwords=" + (0..7 | % { '0x{0:X}' -f (U64 $o ($_*8)) }) -join ' '}};if([long]$next -eq [long]$head -or $next -eq 0){break};$p=$next}}
}
