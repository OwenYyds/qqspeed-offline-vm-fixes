$ErrorActionPreference='Stop'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class LWP { [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a,bool i,int p); [DllImport("kernel32.dll")] public static extern bool ReadProcessMemory(IntPtr h,IntPtr a,byte[] b,int n,out IntPtr r); public static byte[] R(IntPtr h,long a,int n){var b=new byte[n];IntPtr r;return ReadProcessMemory(h,(IntPtr)a,b,n,out r)?b:null;} }
"@
function U64($b,$o){[BitConverter]::ToUInt64($b,$o)}
$g=Get-Process GameApp|Sort-Object StartTime -Descending|Select-Object -First 1;$hp=[LWP]::OpenProcess(0x410,$false,$g.Id);$tk=$g.Modules|? ModuleName -ieq 'Top-Kart.dll';$tb=$tk.BaseAddress.ToInt64();"PID=$($g.Id) base=0x$($tb.ToString('X'))"
$mgr=U64 ([LWP]::R($hp,$tb+0x2403278,8)) 0;"mgr=0x$($mgr.ToString('X'))"
$m=[LWP]::R($hp,[long]$mgr,0x30);for($i=0;$i -lt 6;$i++){" mgr+0x$('{0:X}' -f ($i*8))=0x$((U64 $m ($i*8)).ToString('X'))"}
$beg=U64 $m 8;$end=U64 $m 0x10;$n=[int](($end-$beg)/8);"handlers beg=0x$($beg.ToString('X')) end=0x$($end.ToString('X')) count=$n"
if($beg -and $n -ge 0 -and $n -lt 64){$arr=[LWP]::R($hp,[long]$beg,$n*8);for($i=0;$i -lt $n;$i++){$p=U64 $arr ($i*8);if(!$p){"  [$i] NULL";continue};$o=[LWP]::R($hp,[long]$p,0x40);if(!$o){"  [$i] 0x$($p.ToString('X')) UNREAD";continue};$vt=U64 $o 0;"  [$i] obj=0x$($p.ToString('X')) vt=0x$($vt.ToString('X')) vtRVA=0x$(($vt-$tb).ToString('X'))";$v=[LWP]::R($hp,[long]$vt,0x20);if($v){"    slots: 0x$((U64 $v 0).ToString('X')) 0x$((U64 $v 8).ToString('X')) 0x$((U64 $v 16).ToString('X'))"}}}
