$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LEL2 { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LEL2]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64()
"PID=$($g.Id) base=0x$($tb.ToString('X'))"
$names=@{0x241d7b8='MOUSEMOVE(200)';0x241d7d0='LBUTTONDOWN(201)';0x241d7e8='LBUTTONUP(202)';0x241d800='LBUTTONDBLCLK(203)';0x241d818='RBUTTONDOWN(204)';0x241d828='?'}
foreach($rva in @(0x241d7b8,0x241d7d0,0x241d7e8,0x241d800,0x241d818)){
 $a=$tb+$rva;$b=[LEL2]::R($hp,[long]$a,0x18);if(!$b){"$($names[$rva]) unreadable";continue}
 $flag=$b[0];$head=U64 $b 8
 "$($names[$rva]) objRVA=0x$('{0:X}' -f $rva) active=$flag head=0x$($head.ToString('X'))"
 if($head){$done=New-Object 'System.Collections.Generic.HashSet[long]';$p=$head;$i=0;while($i -lt 100){if(!$done.Add([long]$p)){break};$n=[LEL2]::R($hp,[long]$p,0x20);if(!$n){break};$next=U64 $n 0;$prev=U64 $n 8;$obj=U64 $n 0x10;$dis=$n[0x18];if($i -gt 0 -or $next -eq $head){" node[$i] p=0x$($p.ToString('X')) obj=0x$($obj.ToString('X')) dis=$dis";if($obj){$o=[LEL2]::R($hp,[long]$obj,0x40);if($o){$vt=U64 $o 0;"   obj.vt=0x$($vt.ToString('X')) fields=" + ((0..6|%{'0x{0:X}' -f (U64 $o ($_*8))}) -join ' ')}}};if($next -eq $head -or $next -eq 0){break};$p=$next;$i++}}
}
