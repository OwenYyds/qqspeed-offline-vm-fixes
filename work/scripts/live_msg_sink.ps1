$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LMS { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LMS]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();"PID=$($g.Id) base=0x$($tb.ToString('X'))"
foreach($rva in @(0x2403278,0x2403270,0x2403280,0x2403c58,0x24034d0,0x2403be8)){
 $b=[LMS]::R($hp,$tb+$rva,8);if(!$b){"global+0x$('{0:X}' -f $rva)=UNREAD";continue};$p=U64 $b 0;"global+0x$('{0:X}' -f $rva)=0x$($p.ToString('X'))";if($p -gt 0x10000 -and $p -lt 0x7fffffffffff){$o=[LMS]::R($hp,[long]$p,0x30);if($o){$vt=U64 $o 0;"  vt=0x$($vt.ToString('X')) rva=0x$(($vt-$tb).ToString('X')) obj=" + ((0..5|%{'0x{0:X}' -f (U64 $o ($_*8))}) -join ' ');$v=[LMS]::R($hp,[long]$vt,0x80);if($v){for($i=0;$i -lt 16;$i++){"    slot+0x$('{0:X2}' -f ($i*8))=0x$((U64 $v ($i*8)).ToString('X')) rva=0x$(((U64 $v ($i*8))-$tb).ToString('X'))"}}}}
}
